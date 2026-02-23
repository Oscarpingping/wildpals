import { db } from './connection';
import { logger } from '../utils/logger';
import fs from 'fs';
import path from 'path';

export class DatabaseManager {
    /**
     * 运行所有迁移文件
     */
    static async runMigrations(): Promise<void> {
        try {
            logger.info('Starting database migrations...');

            // 创建迁移记录表
            await this.createMigrationsTable();

            // 获取所有迁移文件
            const migrationsDir = path.join(__dirname, 'migrations');
            const migrationFiles = fs.readdirSync(migrationsDir)
                .filter(file => file.endsWith('.sql'))
                .sort();

            for (const file of migrationFiles) {
                await this.runMigration(file);
            }

            logger.info('Database migrations completed successfully');
        } catch (error) {
            logger.error('Database migrations failed:', error);
            throw error;
        }
    }

    /**
     * 运行所有种子文件
     */
    static async runSeeds(): Promise<void> {
        try {
            logger.info('Starting database seeding...');

            const seedsDir = path.join(__dirname, 'seeds');
            const seedFiles = fs.readdirSync(seedsDir)
                .filter(file => file.endsWith('.sql'))
                .sort();

            for (const file of seedFiles) {
                await this.runSeed(file);
            }

            logger.info('Database seeding completed successfully');
        } catch (error) {
            logger.error('Database seeding failed:', error);
            throw error;
        }
    }

    /**
     * 创建迁移记录表
     */
    private static async createMigrationsTable(): Promise<void> {
        const createTableSQL = `
      CREATE TABLE IF NOT EXISTS schema_migrations (
        id SERIAL PRIMARY KEY,
        migration_name VARCHAR(255) UNIQUE NOT NULL,
        executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `;

        await db.query(createTableSQL);
    }

    /**
     * 运行单个迁移文件
     */
    private static async runMigration(filename: string): Promise<void> {
        try {
            // 检查迁移是否已执行
            const result = await db.query(
                'SELECT id FROM schema_migrations WHERE migration_name = $1',
                [filename]
            );

            if (result.rows.length > 0) {
                logger.info(`Migration ${filename} already executed, skipping`);
                return;
            }

            // 读取并执行迁移文件
            const migrationPath = path.join(__dirname, 'migrations', filename);
            const migrationSQL = fs.readFileSync(migrationPath, 'utf8');

            logger.info(`Executing migration: ${filename}`);
            await db.query(migrationSQL);

            // 记录迁移执行
            await db.query(
                'INSERT INTO schema_migrations (migration_name) VALUES ($1)',
                [filename]
            );

            logger.info(`Migration ${filename} executed successfully`);
        } catch (error) {
            logger.error(`Migration ${filename} failed:`, error);
            throw error;
        }
    }

    /**
     * 运行单个种子文件
     */
    private static async runSeed(filename: string): Promise<void> {
        try {
            const seedPath = path.join(__dirname, 'seeds', filename);
            const seedSQL = fs.readFileSync(seedPath, 'utf8');

            logger.info(`Executing seed: ${filename}`);
            await db.query(seedSQL);

            logger.info(`Seed ${filename} executed successfully`);
        } catch (error) {
            logger.error(`Seed ${filename} failed:`, error);
            // 种子文件失败不应该中断整个过程
            logger.warn(`Continuing with other seeds...`);
        }
    }

    /**
     * 重置数据库（危险操作，仅用于开发环境）
     */
    static async resetDatabase(): Promise<void> {
        if (process.env.NODE_ENV === 'production') {
            throw new Error('Database reset is not allowed in production environment');
        }

        try {
            logger.warn('Resetting database - this will delete all data!');

            // 删除所有表
            await this.dropAllTables();

            // 重新运行迁移和种子
            await this.runMigrations();
            await this.runSeeds();

            logger.info('Database reset completed successfully');
        } catch (error) {
            logger.error('Database reset failed:', error);
            throw error;
        }
    }

    /**
     * 删除所有表
     */
    private static async dropAllTables(): Promise<void> {
        const dropTablesSQL = `
      DO $$ DECLARE
        r RECORD;
      BEGIN
        -- 删除所有外键约束
        FOR r IN (SELECT tablename FROM pg_tables WHERE schemaname = current_schema()) LOOP
          EXECUTE 'DROP TABLE IF EXISTS ' || quote_ident(r.tablename) || ' CASCADE';
        END LOOP;
      END $$;
    `;

        await db.query(dropTablesSQL);
    }

    /**
     * 检查数据库连接
     */
    static async checkConnection(): Promise<boolean> {
        try {
            await db.query('SELECT 1');
            logger.info('Database connection is healthy');
            return true;
        } catch (error) {
            logger.error('Database connection failed:', error);
            return false;
        }
    }

    /**
     * 获取数据库统计信息
     */
    static async getDatabaseStats(): Promise<any> {
        try {
            const stats = await db.query(`
        SELECT 
          schemaname,
          tablename,
          n_tup_ins as inserts,
          n_tup_upd as updates,
          n_tup_del as deletes,
          n_live_tup as live_tuples,
          n_dead_tup as dead_tuples
        FROM pg_stat_user_tables
        ORDER BY n_live_tup DESC;
      `);

            return stats.rows;
        } catch (error) {
            logger.error('Failed to get database stats:', error);
            throw error;
        }
    }

    /**
     * 清理过期数据
     */
    static async cleanupExpiredData(): Promise<void> {
        try {
            logger.info('Starting expired data cleanup...');

            // 清理过期验证码
            const expiredCodes = await db.query(`
        DELETE FROM verification_codes 
        WHERE expires_at < NOW() - INTERVAL '1 day'
        RETURNING id
      `);

            // 清理过期会话
            const expiredSessions = await db.query(`
        DELETE FROM user_sessions 
        WHERE expires_at < NOW() AND is_active = false
        RETURNING id
      `);

            // 清理过期订单
            const expiredOrders = await db.query(`
        UPDATE payment_orders 
        SET status = 'expired'
        WHERE status = 'pending' AND expires_at < NOW()
        RETURNING id
      `);

            logger.info('Expired data cleanup completed', {
                expiredCodes: expiredCodes.rowCount,
                expiredSessions: expiredSessions.rowCount,
                expiredOrders: expiredOrders.rowCount
            });
        } catch (error) {
            logger.error('Expired data cleanup failed:', error);
            throw error;
        }
    }

    /**
     * 备份数据库
     */
    static async backupDatabase(backupPath?: string): Promise<string> {
        if (process.env.NODE_ENV === 'production') {
            throw new Error('Database backup should be handled by external tools in production');
        }

        try {
            const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
            const filename = `backup_${timestamp}.sql`;
            const fullPath = backupPath || path.join(__dirname, '..', '..', 'backups', filename);

            // 确保备份目录存在
            const backupDir = path.dirname(fullPath);
            if (!fs.existsSync(backupDir)) {
                fs.mkdirSync(backupDir, { recursive: true });
            }

            // 这里应该使用 pg_dump 命令，但为了简化，我们只记录日志
            logger.info(`Database backup would be created at: ${fullPath}`);
            logger.warn('Actual backup implementation requires pg_dump command');

            return fullPath;
        } catch (error) {
            logger.error('Database backup failed:', error);
            throw error;
        }
    }

    /**
     * 验证数据完整性
     */
    static async validateDataIntegrity(): Promise<any> {
        try {
            logger.info('Starting data integrity validation...');

            const validationResults = {
                orphanedTopics: 0,
                orphanedMessages: 0,
                orphanedAnalyses: 0,
                inconsistentStats: 0
            };

            // 检查孤立的话题（没有对应用户的话题）
            const orphanedTopics = await db.query(`
        SELECT COUNT(*) as count
        FROM topics t
        LEFT JOIN users u ON t.user_id = u.id
        WHERE u.id IS NULL AND t.user_id IS NOT NULL
      `);
            validationResults.orphanedTopics = parseInt(orphanedTopics.rows[0].count);

            // 检查孤立的消息（没有对应话题的消息）
            const orphanedMessages = await db.query(`
        SELECT COUNT(*) as count
        FROM topic_messages tm
        LEFT JOIN topics t ON tm.topic_id = t.id
        WHERE t.id IS NULL
      `);
            validationResults.orphanedMessages = parseInt(orphanedMessages.rows[0].count);

            // 检查孤立的图片分析（没有对应用户的分析）
            const orphanedAnalyses = await db.query(`
        SELECT COUNT(*) as count
        FROM image_analyses ia
        LEFT JOIN users u ON ia.user_id = u.id
        WHERE u.id IS NULL AND ia.user_id IS NOT NULL
      `);
            validationResults.orphanedAnalyses = parseInt(orphanedAnalyses.rows[0].count);

            // 检查统计数据不一致
            const inconsistentStats = await db.query(`
        SELECT COUNT(*) as count
        FROM user_stats us
        LEFT JOIN users u ON us.user_id = u.id
        WHERE u.id IS NULL
      `);
            validationResults.inconsistentStats = parseInt(inconsistentStats.rows[0].count);

            logger.info('Data integrity validation completed', validationResults);
            return validationResults;
        } catch (error) {
            logger.error('Data integrity validation failed:', error);
            throw error;
        }
    }
}