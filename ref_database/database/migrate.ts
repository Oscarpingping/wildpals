import fs from 'fs';
import path from 'path';
import { db } from './connection';
import { logger } from '../utils/logger';

interface Migration {
  id: string;
  filename: string;
  sql: string;
}

class MigrationRunner {
  private migrationsDir: string;

  constructor() {
    this.migrationsDir = path.join(__dirname, 'migrations');
  }

  async createMigrationsTable(): Promise<void> {
    const sql = `
      CREATE TABLE IF NOT EXISTS migrations (
        id VARCHAR(255) PRIMARY KEY,
        filename VARCHAR(255) NOT NULL,
        executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `;
    
    await db.query(sql);
    logger.info('Migrations table created or already exists');
  }

  async getExecutedMigrations(): Promise<string[]> {
    const result = await db.query('SELECT id FROM migrations ORDER BY executed_at');
    return result.rows.map((row: any) => row.id);
  }

  async getMigrationFiles(): Promise<Migration[]> {
    const files = fs.readdirSync(this.migrationsDir)
      .filter(file => file.endsWith('.sql'))
      .sort();

    const migrations: Migration[] = [];
    
    for (const filename of files) {
      const filePath = path.join(this.migrationsDir, filename);
      const sql = fs.readFileSync(filePath, 'utf8');
      const id = filename.replace('.sql', '');
      
      migrations.push({ id, filename, sql });
    }

    return migrations;
  }

  async executeMigration(migration: Migration): Promise<void> {
    logger.info(`Executing migration: ${migration.filename}`);
    
    await db.transaction(async (client) => {
      // 执行迁移SQL
      await client.query(migration.sql);
      
      // 记录迁移执行
      await client.query(
        'INSERT INTO migrations (id, filename) VALUES ($1, $2)',
        [migration.id, migration.filename]
      );
    });

    logger.info(`Migration completed: ${migration.filename}`);
  }

  async runMigrations(): Promise<void> {
    try {
      await this.createMigrationsTable();
      
      const executedMigrations = await this.getExecutedMigrations();
      const allMigrations = await this.getMigrationFiles();
      
      const pendingMigrations = allMigrations.filter(
        migration => !executedMigrations.includes(migration.id)
      );

      if (pendingMigrations.length === 0) {
        logger.info('No pending migrations');
        return;
      }

      logger.info(`Found ${pendingMigrations.length} pending migrations`);

      for (const migration of pendingMigrations) {
        await this.executeMigration(migration);
      }

      logger.info('All migrations completed successfully');
    } catch (error) {
      logger.error('Migration failed:', error);
      throw error;
    }
  }

  async rollbackMigration(migrationId: string): Promise<void> {
    logger.warn(`Rolling back migration: ${migrationId}`);
    
    await db.transaction(async (client) => {
      // 删除迁移记录
      await client.query('DELETE FROM migrations WHERE id = $1', [migrationId]);
    });

    logger.info(`Migration rolled back: ${migrationId}`);
  }

  async getMigrationStatus(): Promise<any[]> {
    const executedMigrations = await this.getExecutedMigrations();
    const allMigrations = await this.getMigrationFiles();

    return allMigrations.map(migration => ({
      id: migration.id,
      filename: migration.filename,
      executed: executedMigrations.includes(migration.id)
    }));
  }
}

export const migrationRunner = new MigrationRunner();

// CLI工具
async function main() {
  const command = process.argv[2];
  
  try {
    await db.connect();
    
    switch (command) {
      case 'up':
        await migrationRunner.runMigrations();
        break;
      case 'status':
        const status = await migrationRunner.getMigrationStatus();
        console.table(status);
        break;
      case 'rollback':
        const migrationId = process.argv[3];
        if (!migrationId) {
          throw new Error('Migration ID required for rollback');
        }
        await migrationRunner.rollbackMigration(migrationId);
        break;
      default:
        console.log('Usage: npm run db:migrate [up|status|rollback <migration_id>]');
        break;
    }
  } catch (error) {
    logger.error('Migration command failed:', error);
    process.exit(1);
  } finally {
    await db.disconnect();
  }
}

// 如果直接运行此文件，执行CLI
if (require.main === module) {
  main();
}