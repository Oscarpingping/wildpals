import { Pool, PoolClient } from 'pg';
import { logger } from '../utils/logger';

class DatabaseConnection {
  private pool: Pool;
  private isConnected: boolean = false;

  constructor() {
    const dbConfig = process.env.DB_HOST?.startsWith('/')
      ? {
        host: process.env.DB_HOST, // Unix Domain Socket 路径
        database: process.env.DB_NAME,
        user: process.env.DB_USER || 'postgres',
        password: process.env.DB_PASSWORD || '',
        max: 20, // 最大连接数
        idleTimeoutMillis: 30000, // 空闲连接超时
        connectionTimeoutMillis: 2000, // 连接超时
      }
      : {
        host: process.env.DB_HOST || 'localhost',
        port: parseInt(process.env.DB_PORT || '5432'),
        database: process.env.DB_NAME,
        user: process.env.DB_USER || 'postgres',
        password: process.env.DB_PASSWORD || '',
        max: 20,
        idleTimeoutMillis: 30000,
        connectionTimeoutMillis: 2000,
      };

    logger.info('Initializing database connection with config:', {
      host: dbConfig.host,
      port: dbConfig.port,
      database: dbConfig.database,
      user: dbConfig.user,
      password: dbConfig.password ? '***' : '(empty)',
      max: dbConfig.max
    });

    this.pool = new Pool(dbConfig);

    // 监听连接事件
    this.pool.on('connect', () => {
      if (!this.isConnected) {
        this.isConnected = true;
        logger.info('===========================================');
        logger.info('✓ Database connection established successfully');
        logger.info('Connection details:', {
          host: dbConfig.host,
          port: dbConfig.port,
          database: dbConfig.database,
          user: dbConfig.user,
          password: '***'
        });
        logger.info('===========================================');
      }
    });

    this.pool.on('error', (err) => {
      this.isConnected = false;
      logger.error('===========================================');
      logger.error('✗ Database connection error:', err);
      logger.error('Connection details:', {
        host: dbConfig.host,
        port: dbConfig.port,
        database: dbConfig.database,
        user: dbConfig.user,
        password: '***'
      });
      logger.error('===========================================');
    });

    // 不立即连接，等待自动初始化完成后再连接

    // 启动健康检查
    this.startHealthCheck();
  }

  async connect(): Promise<void> {
    try {
      // 测试连接
      const client = await this.pool.connect();
      await client.query('SELECT NOW()');
      client.release();

      this.isConnected = true;
      logger.info('Database connected successfully');
    } catch (error) {
      logger.error('Failed to connect to database:', error);
      throw error;
    }
  }

  async connectWithRetry(maxRetries: number = 10, baseDelay: number = 3000): Promise<void> {
    let lastError: Error | null = null;

    for (let attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        await this.connect();
        logger.info(`Database connection successful on attempt ${attempt}`);
        return;
      } catch (error) {
        lastError = error as Error;
        logger.warn(`Database connection attempt ${attempt}/${maxRetries} failed:`, error);

        if (attempt < maxRetries) {
          const delay = baseDelay * attempt; // 递增延迟
          logger.info(`Retrying in ${delay}ms...`);
          await new Promise(resolve => setTimeout(resolve, delay));
        }
      }
    }

    throw new Error(`Failed to connect to database after ${maxRetries} attempts. Last error: ${lastError?.message}`);
  }

  async testConnection(): Promise<void> {
    if (!this.isConnected) {
      await this.connect();
    } else {
      // 测试现有连接
      try {
        const client = await this.pool.connect();
        await client.query('SELECT 1');
        client.release();
        logger.info('Database connection test successful');
      } catch (error) {
        logger.error('Database connection test failed:', error);
        throw error;
      }
    }
  }

  async disconnect(): Promise<void> {
    try {
      await this.pool.end();
      this.isConnected = false;
      logger.info('Database disconnected');
    } catch (error) {
      logger.error('Error disconnecting from database:', error);
      throw error;
    }
  }

  async end(): Promise<void> {
    return this.disconnect();
  }

  async query(text: string, params?: any[]): Promise<any> {
    // 如果没有连接，尝试重新连接
    if (!this.isConnected) {
      try {
        await this.connect();
      } catch (error) {
        if (error instanceof Error) {
          logger.error('Failed to establish database connection:', {
            error: error.message,
            stack: error.stack
          });
        }
        throw new Error('Could not establish database connection');
      }
    }

    const start = Date.now();
    try {
      const result = await this.pool.query(text, params);
      const duration = Date.now() - start;

      // 只在需要调试时输出查询日志
      // logger.debug('Query executed', {
      //   query: text,
      //   duration: `${duration}ms`,
      //   rows: result.rowCount
      // });

      return result;
    } catch (error) {
      if (error instanceof Error) {
        logger.error('Database query error:', {
          query: text,
          params,
          error: error.message,
          stack: error.stack
        });
      }
      throw error;
    }
  }

  async queryWithoutRetry(text: string, params?: any[]): Promise<any> {
    const start = Date.now();
    try {
      const result = await this.pool.query(text, params);
      const duration = Date.now() - start;

      // 只在需要调试时输出查询日志
      // logger.debug('Query executed (no retry)', {
      //   query: text,
      //   duration: `${duration}ms`,
      //   rows: result.rowCount
      // });

      return result;
    } catch (error) {
      if (error instanceof Error) {
        logger.error('Database query error (no retry):', {
          query: text,
          params,
          error: error.message
        });
      }
      throw error;
    }
  }

  async queryWithRetry(text: string, params?: any[], maxRetries: number = 3): Promise<any> {
    let lastError: Error | null = null;

    for (let attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        return await this.query(text, params);
      } catch (error) {
        lastError = error as Error;
        logger.warn(`Query attempt ${attempt}/${maxRetries} failed:`, error);

        if (attempt < maxRetries) {
          const delay = 1000 * attempt; // 递增延迟：1s, 2s, 3s
          logger.info(`Retrying query in ${delay}ms...`);
          await new Promise(resolve => setTimeout(resolve, delay));
        }
      }
    }

    throw new Error(`Query failed after ${maxRetries} attempts. Last error: ${lastError?.message}`);
  }

  async getClient(): Promise<PoolClient> {
    return await this.pool.connect();
  }

  async transaction<T>(callback: (client: PoolClient) => Promise<T>): Promise<T> {
    const client = await this.getClient();

    try {
      await client.query('BEGIN');
      const result = await callback(client);
      await client.query('COMMIT');
      return result;
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  isHealthy(): boolean {
    return this.isConnected;
  }

  /**
   * 返回当前连接池统计信息和健康状态，供健康检查接口使用
   */
  getConnectionStats() {
    try {
      const poolInfo = this.getPoolInfo();
      return {
        healthy: this.isHealthy(),
        pool: poolInfo
      };
    } catch (error) {
      return {
        healthy: false,
        pool: {
          totalCount: 0,
          idleCount: 0,
          waitingCount: 0
        },
        error: error instanceof Error ? error.message : String(error)
      };
    }
  }

  getPoolInfo() {
    return {
      totalCount: this.pool.totalCount,
      idleCount: this.pool.idleCount,
      waitingCount: this.pool.waitingCount
    };
  }

  private startHealthCheck(): void {
    // 每30秒检查一次数据库连接健康状态
    setInterval(async () => {
      // 只有在已连接状态下才进行健康检查
      if (this.isConnected) {
        try {
          await this.queryWithoutRetry('SELECT 1');
        } catch (error) {
          this.isConnected = false;
          logger.warn('Database health check failed, connection marked as disconnected');
        }
      }
    }, 30000);
  }
}

// 创建单例实例
export const db = new DatabaseConnection();

// 导出连接函数
export async function connectDatabase(): Promise<void> {
  await db.connect();
}

// 导出断开连接函数
export async function disconnectDatabase(): Promise<void> {
  await db.disconnect();
}

export default db;