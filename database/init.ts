#!/usr/bin/env node

/**
 * 数据库初始化脚本
 * 用于初始化数据库结构和基础数据
 */

import { DatabaseManager } from './DatabaseManager';
import { logger } from '../utils/logger';
import { db } from './connection';

async function initializeDatabase() {
  try {
    logger.info('Starting database initialization...');
    
    // 检查数据库连接
    const isConnected = await DatabaseManager.checkConnection();
    if (!isConnected) {
      throw new Error('Failed to connect to database');
    }
    
    // 运行迁移
    await DatabaseManager.runMigrations();
    
    // 运行种子数据
    await DatabaseManager.runSeeds();
    
    // 验证数据完整性
    const validationResults = await DatabaseManager.validateDataIntegrity();
    
    if (validationResults.orphanedTopics > 0 || 
        validationResults.orphanedMessages > 0 || 
        validationResults.orphanedAnalyses > 0) {
      logger.warn('Data integrity issues found:', validationResults);
    }
    
    // 获取数据库统计信息
    const stats = await DatabaseManager.getDatabaseStats();
    logger.info('Database statistics:', {
      totalTables: stats.length,
      totalRecords: stats.reduce((sum: number, table: any) => sum + parseInt(table.live_tuples), 0)
    });
    
    logger.info('Database initialization completed successfully!');
    
  } catch (error) {
    logger.error('Database initialization failed:', error);
    process.exit(1);
  } finally {
    // 关闭数据库连接
    await db.end();
  }
}

async function resetDatabase() {
  try {
    logger.warn('Starting database reset...');
    
    if (process.env.NODE_ENV === 'production') {
      throw new Error('Database reset is not allowed in production environment');
    }
    
    // 重置数据库
    await DatabaseManager.resetDatabase();
    
    logger.info('Database reset completed successfully!');
    
  } catch (error) {
    logger.error('Database reset failed:', error);
    process.exit(1);
  } finally {
    // 关闭数据库连接
    await db.end();
  }
}

async function cleanupDatabase() {
  try {
    logger.info('Starting database cleanup...');
    
    // 清理过期数据
    await DatabaseManager.cleanupExpiredData();
    
    logger.info('Database cleanup completed successfully!');
    
  } catch (error) {
    logger.error('Database cleanup failed:', error);
    process.exit(1);
  } finally {
    // 关闭数据库连接
    await db.end();
  }
}

async function validateDatabase() {
  try {
    logger.info('Starting database validation...');
    
    // 验证数据完整性
    const results = await DatabaseManager.validateDataIntegrity();
    
    // 获取统计信息
    const stats = await DatabaseManager.getDatabaseStats();
    
    console.log('\n=== Database Validation Results ===');
    console.log('Data Integrity:', results);
    console.log('\nTable Statistics:');
    stats.forEach((table: any) => {
      console.log(`  ${table.tablename}: ${table.live_tuples} records`);
    });
    
    logger.info('Database validation completed successfully!');
    
  } catch (error) {
    logger.error('Database validation failed:', error);
    process.exit(1);
  } finally {
    // 关闭数据库连接
    await db.end();
  }
}

// 命令行参数处理
const command = process.argv[2];

switch (command) {
  case 'init':
    initializeDatabase();
    break;
  case 'reset':
    resetDatabase();
    break;
  case 'cleanup':
    cleanupDatabase();
    break;
  case 'validate':
    validateDatabase();
    break;
  default:
    console.log(`
Usage: npm run db:command [command]

Commands:
  init     - Initialize database with migrations and seeds
  reset    - Reset database (development only)
  cleanup  - Clean up expired data
  validate - Validate data integrity

Examples:
  npm run db:init
  npm run db:reset
  npm run db:cleanup
  npm run db:validate
`);
    process.exit(1);
}