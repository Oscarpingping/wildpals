import { db } from './postgres.js';

export interface DatabaseConfig {
  isConnected: boolean;
  url?: string;
  hasValidConfig: boolean;
  error?: string;
}

export class DatabaseManager {
  private static instance: DatabaseManager;
  private config: DatabaseConfig = {
    isConnected: false,
    hasValidConfig: false,
  };

  private constructor() {
    this.checkConnection();
  }

  public static getInstance(): DatabaseManager {
    if (!DatabaseManager.instance) {
      DatabaseManager.instance = new DatabaseManager();
    }
    return DatabaseManager.instance;
  }

  private async checkConnection(): Promise<void> {
    try {
      // Check if database is configured
      const dbHost = process.env.DB_HOST;
      const dbName = process.env.DB_NAME;
      
      if (!dbHost || !dbName) {
        this.config = {
          isConnected: false,
          hasValidConfig: false,
          error: 'Database not configured - missing DB_HOST or DB_NAME environment variables'
        };
        return;
      }

      // Test the connection
      const result = await db.query('SELECT 1 FROM public.profiles LIMIT 1');

      this.config = {
        isConnected: true,
        hasValidConfig: true,
        url: `postgresql://${dbHost}:${process.env.DB_PORT || 5432}/${dbName}`,
      };

      console.log('✅ Database connection successful');
    } catch (error) {
      this.config = {
        isConnected: false,
        hasValidConfig: !!(process.env.DB_HOST && process.env.DB_NAME),
        error: error instanceof Error ? error.message : 'Unknown database error'
      };
      
      console.error('❌ Database connection failed:', error);
    }
  }

  public getConfig(): DatabaseConfig {
    return { ...this.config };
  }

  public async testConnection(): Promise<DatabaseConfig> {
    await this.checkConnection();
    return this.getConfig();
  }

  public async ensureTablesExist(): Promise<boolean> {
    if (!db.isHealthy()) {
      console.error('Database not configured');
      return false;
    }

    try {
      // Check if essential tables exist in public schema
      const tables = ['profiles', 'clubs', 'activities', 'club_memberships'];
      
      for (const table of tables) {
        const result = await db.query(
          `SELECT EXISTS (
            SELECT FROM information_schema.tables 
            WHERE table_schema = 'public' 
            AND table_name = $1
          )`,
          [table]
        );
        
        if (!result.rows[0].exists) {
          console.error(`Table 'public.${table}' does not exist`);
          return false;
        }
      }

      console.log('✅ All required tables exist');
      return true;
    } catch (error) {
      console.error('❌ Table check failed:', error);
      return false;
    }
  }

  public async initializeDatabase(): Promise<boolean> {
    if (!db.isHealthy()) {
      try {
        await db.connect();
      } catch (error) {
        console.error('Cannot initialize database - connection failed');
        return false;
      }
    }

    try {
      console.log('🔄 Initializing database...');
      
      // Check connection first
      const config = await this.testConnection();
      if (!config.isConnected) {
        throw new Error('Database connection failed');
      }

      // Ensure tables exist
      const tablesExist = await this.ensureTablesExist();
      if (!tablesExist) {
        console.warn('⚠️ Some database tables may be missing. Run the SQL scripts in database/ folder.');
      }

      console.log('✅ Database initialization complete');
      return true;
    } catch (error) {
      console.error('❌ Database initialization failed:', error);
      return false;
    }
  }

  public getConnectionStatus(): string {
    if (!this.config.hasValidConfig) {
      return 'NOT_CONFIGURED';
    }
    if (!this.config.isConnected) {
      return 'DISCONNECTED';
    }
    return 'CONNECTED';
  }

  public getHealthCheck() {
    return {
      status: this.getConnectionStatus(),
      timestamp: new Date().toISOString(),
      config: {
        hasDbHost: !!process.env.DB_HOST,
        hasDbName: !!process.env.DB_NAME,
        hasDbUser: !!process.env.DB_USER,
        isProduction: process.env.NODE_ENV === 'production',
      },
      error: this.config.error,
      pool: db.getConnectionStats(),
    };
  }
}

// Export singleton instance
export const databaseManager = DatabaseManager.getInstance();

// Environment variable validation
export function validateEnvironmentVariables(): {
  isValid: boolean;
  missing: string[];
  warnings: string[];
} {
  const required = [
    'DB_HOST',
    'DB_NAME',
    'DB_USER'
  ];

  const optional = [
    'DB_PASSWORD',
    'DB_PORT'
  ];

  const missing: string[] = [];
  const warnings: string[] = [];

  // Check required variables
  required.forEach(key => {
    if (!process.env[key]) {
      missing.push(key);
    }
  });

  // Check optional variables
  optional.forEach(key => {
    if (!process.env[key]) {
      warnings.push(`${key} is not set (optional but recommended)`);
    }
  });

  return {
    isValid: missing.length === 0,
    missing,
    warnings,
  };
}

// Helper to get database status for debugging
export async function getDatabaseStatus() {
  const manager = DatabaseManager.getInstance();
  const envValidation = validateEnvironmentVariables();
  const healthCheck = manager.getHealthCheck();
  
  return {
    environment: envValidation,
    connection: healthCheck,
    database: db.getConnectionStats(),
  };
}
