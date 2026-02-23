import fs from 'fs';
import path from 'path';
import { db } from './connection';
import { logger } from '../utils/logger';

interface Seed {
  id: string;
  filename: string;
  sql: string;
}

class SeedRunner {
  private seedsDir: string;

  constructor() {
    this.seedsDir = path.join(__dirname, 'seeds');
  }

  async createSeedsTable(): Promise<void> {
    const sql = `
      CREATE TABLE IF NOT EXISTS seeds (
        id VARCHAR(255) PRIMARY KEY,
        filename VARCHAR(255) NOT NULL,
        executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `;
    
    await db.query(sql);
    logger.info('Seeds table created or already exists');
  }

  async getExecutedSeeds(): Promise<string[]> {
    const result = await db.query('SELECT id FROM seeds ORDER BY executed_at');
    return result.rows.map((row: any) => row.id);
  }

  async getSeedFiles(): Promise<Seed[]> {
    const files = fs.readdirSync(this.seedsDir)
      .filter(file => file.endsWith('.sql'))
      .sort();

    const seeds: Seed[] = [];
    
    for (const filename of files) {
      const filePath = path.join(this.seedsDir, filename);
      const sql = fs.readFileSync(filePath, 'utf8');
      const id = filename.replace('.sql', '');
      
      seeds.push({ id, filename, sql });
    }

    return seeds;
  }

  async executeSeed(seed: Seed): Promise<void> {
    logger.info(`Executing seed: ${seed.filename}`);
    
    await db.transaction(async (client) => {
      // 执行种子SQL
      await client.query(seed.sql);
      
      // 记录种子执行
      await client.query(
        'INSERT INTO seeds (id, filename) VALUES ($1, $2) ON CONFLICT (id) DO NOTHING',
        [seed.id, seed.filename]
      );
    });

    logger.info(`Seed completed: ${seed.filename}`);
  }

  async runSeeds(force: boolean = false): Promise<void> {
    try {
      await this.createSeedsTable();
      
      const executedSeeds = await this.getExecutedSeeds();
      const allSeeds = await this.getSeedFiles();
      
      let seedsToRun: Seed[];
      
      if (force) {
        seedsToRun = allSeeds;
        logger.info('Force mode: running all seeds');
      } else {
        seedsToRun = allSeeds.filter(
          seed => !executedSeeds.includes(seed.id)
        );
      }

      if (seedsToRun.length === 0) {
        logger.info('No pending seeds');
        return;
      }

      logger.info(`Found ${seedsToRun.length} seeds to run`);

      for (const seed of seedsToRun) {
        await this.executeSeed(seed);
      }

      logger.info('All seeds completed successfully');
    } catch (error) {
      logger.error('Seeding failed:', error);
      throw error;
    }
  }

  async resetSeeds(): Promise<void> {
    logger.warn('Resetting all seed records');
    
    await db.query('DELETE FROM seeds');
    logger.info('All seed records cleared');
  }

  async getSeedStatus(): Promise<any[]> {
    const executedSeeds = await this.getExecutedSeeds();
    const allSeeds = await this.getSeedFiles();

    return allSeeds.map(seed => ({
      id: seed.id,
      filename: seed.filename,
      executed: executedSeeds.includes(seed.id)
    }));
  }
}

export const seedRunner = new SeedRunner();

// CLI工具
async function main() {
  const command = process.argv[2];
  const force = process.argv.includes('--force');
  
  try {
    await db.connect();
    
    switch (command) {
      case 'run':
        await seedRunner.runSeeds(force);
        break;
      case 'status':
        const status = await seedRunner.getSeedStatus();
        console.table(status);
        break;
      case 'reset':
        await seedRunner.resetSeeds();
        break;
      default:
        console.log('Usage: npm run db:seed [run|status|reset] [--force]');
        console.log('  run: Execute pending seeds');
        console.log('  run --force: Execute all seeds (including already executed)');
        console.log('  status: Show seed execution status');
        console.log('  reset: Clear all seed records');
        break;
    }
  } catch (error) {
    logger.error('Seed command failed:', error);
    process.exit(1);
  } finally {
    await db.disconnect();
  }
}

// 如果直接运行此文件，执行CLI
if (require.main === module) {
  main();
}