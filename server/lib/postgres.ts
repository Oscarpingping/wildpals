import { Pool, PoolClient, QueryResult } from 'pg';

class PostgresConnection {
  private pool: Pool;
  private isConnected: boolean = false;

  constructor() {
    const dbConfig = {
      host: process.env.DB_HOST || 'localhost',
      port: parseInt(process.env.DB_PORT || '5432'),
      database: process.env.DB_NAME || 'yydb',
      user: process.env.DB_USER || 'postgres',
      password: process.env.DB_PASSWORD || '',
      max: 20, // 最大连接数
      idleTimeoutMillis: 30000, // 空闲连接超时
      connectionTimeoutMillis: 2000, // 连接超时
    };

    console.log('🔄 Initializing PostgreSQL connection:', {
      host: dbConfig.host,
      port: dbConfig.port,
      database: dbConfig.database,
      user: dbConfig.user,
    });

    this.pool = new Pool(dbConfig);

    // 监听连接事件
    this.pool.on('connect', () => {
      if (!this.isConnected) {
        this.isConnected = true;
        console.log('✅ PostgreSQL connection established successfully');
      }
    });

    this.pool.on('error', (err) => {
      this.isConnected = false;
      console.error('❌ PostgreSQL connection error:', err);
    });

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
      console.log('✅ PostgreSQL connected successfully');
    } catch (error) {
      console.error('❌ Failed to connect to PostgreSQL:', error);
      throw error;
    }
  }

  async query(text: string, params?: any[]): Promise<QueryResult> {
    // 如果没有连接，尝试重新连接
    if (!this.isConnected) {
      try {
        await this.connect();
      } catch (error) {
        console.error('Failed to establish database connection:', error);
        throw new Error('Could not establish database connection');
      }
    }

    try {
      const result = await this.pool.query(text, params);
      return result;
    } catch (error) {
      console.error('Database query error:', {
        query: text,
        params,
        error: error instanceof Error ? error.message : error,
      });
      throw error;
    }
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

  async disconnect(): Promise<void> {
    try {
      await this.pool.end();
      this.isConnected = false;
      console.log('PostgreSQL disconnected');
    } catch (error) {
      console.error('Error disconnecting from PostgreSQL:', error);
      throw error;
    }
  }

  isHealthy(): boolean {
    return this.isConnected;
  }

  getConnectionStats() {
    return {
      healthy: this.isHealthy(),
      pool: {
        totalCount: this.pool.totalCount,
        idleCount: this.pool.idleCount,
        waitingCount: this.pool.waitingCount,
      },
    };
  }

  private startHealthCheck(): void {
    // 每30秒检查一次数据库连接健康状态
    setInterval(async () => {
      if (this.isConnected) {
        try {
          await this.pool.query('SELECT 1');
        } catch (error) {
          this.isConnected = false;
          console.warn('Database health check failed, connection marked as disconnected');
        }
      }
    }, 30000);
  }
}

// 创建单例实例
export const db = new PostgresConnection();

// 导出连接函数
export async function connectDatabase(): Promise<void> {
  await db.connect();
}

// 导出断开连接函数
export async function disconnectDatabase(): Promise<void> {
  await db.disconnect();
}

export default db;
