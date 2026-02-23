import { db } from './postgres.js';
import { QueryResult } from 'pg';

/**
 * 数据库查询辅助函数
 * 提供类似 Supabase 的查询接口，但使用原生 PostgreSQL
 */

export interface QueryBuilder {
  from(table: string): QueryBuilder;
  select(columns?: string): QueryBuilder;
  insert(data: any): QueryBuilder;
  update(data: any): QueryBuilder;
  delete(): QueryBuilder;
  eq(column: string, value: any): QueryBuilder;
  neq(column: string, value: any): QueryBuilder;
  gt(column: string, value: any): QueryBuilder;
  gte(column: string, value: any): QueryBuilder;
  lt(column: string, value: any): QueryBuilder;
  lte(column: string, value: any): QueryBuilder;
  like(column: string, pattern: string): QueryBuilder;
  ilike(column: string, pattern: string): QueryBuilder;
  in(column: string, values: any[]): QueryBuilder;
  is(column: string, value: null | boolean): QueryBuilder;
  order(column: string, options?: { ascending?: boolean }): QueryBuilder;
  limit(count: number): QueryBuilder;
  offset(count: number): QueryBuilder;
  single(): QueryBuilder;
  execute(): Promise<{ data: any; error: any }>;
}

class PostgresQueryBuilder implements QueryBuilder {
  private tableName: string = '';
  private selectColumns: string = '*';
  private whereConditions: string[] = [];
  private whereParams: any[] = [];
  private orderByClause: string = '';
  private limitClause: string = '';
  private offsetClause: string = '';
  private operation: 'select' | 'insert' | 'update' | 'delete' = 'select';
  private insertData: any = null;
  private updateData: any = null;
  private returnSingle: boolean = false;

  from(table: string): QueryBuilder {
    this.tableName = table;
    return this;
  }

  select(columns: string = '*'): QueryBuilder {
    this.operation = 'select';
    this.selectColumns = columns;
    return this;
  }

  insert(data: any): QueryBuilder {
    this.operation = 'insert';
    this.insertData = Array.isArray(data) ? data : [data];
    return this;
  }

  update(data: any): QueryBuilder {
    this.operation = 'update';
    this.updateData = data;
    return this;
  }

  delete(): QueryBuilder {
    this.operation = 'delete';
    return this;
  }

  eq(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} = $${this.whereParams.length}`);
    return this;
  }

  neq(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} != $${this.whereParams.length}`);
    return this;
  }

  gt(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} > $${this.whereParams.length}`);
    return this;
  }

  gte(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} >= $${this.whereParams.length}`);
    return this;
  }

  lt(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} < $${this.whereParams.length}`);
    return this;
  }

  lte(column: string, value: any): QueryBuilder {
    this.whereParams.push(value);
    this.whereConditions.push(`${column} <= $${this.whereParams.length}`);
    return this;
  }

  like(column: string, pattern: string): QueryBuilder {
    this.whereParams.push(pattern);
    this.whereConditions.push(`${column} LIKE $${this.whereParams.length}`);
    return this;
  }

  ilike(column: string, pattern: string): QueryBuilder {
    this.whereParams.push(pattern);
    this.whereConditions.push(`${column} ILIKE $${this.whereParams.length}`);
    return this;
  }

  in(column: string, values: any[]): QueryBuilder {
    this.whereParams.push(values);
    this.whereConditions.push(`${column} = ANY($${this.whereParams.length})`);
    return this;
  }

  is(column: string, value: null | boolean): QueryBuilder {
    if (value === null) {
      this.whereConditions.push(`${column} IS NULL`);
    } else {
      this.whereParams.push(value);
      this.whereConditions.push(`${column} IS $${this.whereParams.length}`);
    }
    return this;
  }

  order(column: string, options?: { ascending?: boolean }): QueryBuilder {
    const direction = options?.ascending === false ? 'DESC' : 'ASC';
    this.orderByClause = `ORDER BY ${column} ${direction}`;
    return this;
  }

  limit(count: number): QueryBuilder {
    this.limitClause = `LIMIT ${count}`;
    return this;
  }

  offset(count: number): QueryBuilder {
    this.offsetClause = `OFFSET ${count}`;
    return this;
  }

  single(): QueryBuilder {
    this.returnSingle = true;
    this.limitClause = 'LIMIT 1';
    return this;
  }

  async execute(): Promise<{ data: any; error: any }> {
    try {
      let query = '';
      let params: any[] = [];

      switch (this.operation) {
        case 'select':
          query = this.buildSelectQuery();
          params = this.whereParams;
          break;
        case 'insert':
          const insertResult = this.buildInsertQuery();
          query = insertResult.query;
          params = insertResult.params;
          break;
        case 'update':
          const updateResult = this.buildUpdateQuery();
          query = updateResult.query;
          params = updateResult.params;
          break;
        case 'delete':
          query = this.buildDeleteQuery();
          params = this.whereParams;
          break;
      }

      const result = await db.query(query, params);

      if (this.returnSingle) {
        return { data: result.rows[0] || null, error: null };
      }

      return { data: result.rows, error: null };
    } catch (error) {
      console.error('Database query error:', error);
      return { data: null, error };
    }
  }

  private buildSelectQuery(): string {
    let query = `SELECT ${this.selectColumns} FROM public.${this.tableName}`;

    if (this.whereConditions.length > 0) {
      query += ` WHERE ${this.whereConditions.join(' AND ')}`;
    }

    if (this.orderByClause) {
      query += ` ${this.orderByClause}`;
    }

    if (this.limitClause) {
      query += ` ${this.limitClause}`;
    }

    if (this.offsetClause) {
      query += ` ${this.offsetClause}`;
    }

    return query;
  }

  private buildInsertQuery(): { query: string; params: any[] } {
    if (!this.insertData || this.insertData.length === 0) {
      throw new Error('No data to insert');
    }

    const firstRow = this.insertData[0];
    const columns = Object.keys(firstRow);
    const values: any[] = [];
    const valuePlaceholders: string[] = [];

    this.insertData.forEach((row: any, rowIndex: number) => {
      const rowPlaceholders: string[] = [];
      columns.forEach((col) => {
        values.push(row[col]);
        rowPlaceholders.push(`$${values.length}`);
      });
      valuePlaceholders.push(`(${rowPlaceholders.join(', ')})`);
    });

    const query = `INSERT INTO public.${this.tableName} (${columns.join(', ')}) VALUES ${valuePlaceholders.join(', ')} RETURNING *`;

    return { query, params: values };
  }

  private buildUpdateQuery(): { query: string; params: any[] } {
    if (!this.updateData) {
      throw new Error('No data to update');
    }

    const columns = Object.keys(this.updateData);
    const params: any[] = [];
    const setClauses: string[] = [];

    columns.forEach((col) => {
      params.push(this.updateData[col]);
      setClauses.push(`${col} = $${params.length}`);
    });

    let query = `UPDATE public.${this.tableName} SET ${setClauses.join(', ')}`;

    if (this.whereConditions.length > 0) {
      // Adjust parameter numbers for WHERE clause
      const adjustedWhereConditions = this.whereConditions.map((condition) => {
        return condition.replace(/\$(\d+)/g, (match, num) => {
          return `$${parseInt(num) + params.length}`;
        });
      });
      query += ` WHERE ${adjustedWhereConditions.join(' AND ')}`;
      params.push(...this.whereParams);
    }

    query += ' RETURNING *';

    return { query, params };
  }

  private buildDeleteQuery(): string {
    let query = `DELETE FROM public.${this.tableName}`;

    if (this.whereConditions.length > 0) {
      query += ` WHERE ${this.whereConditions.join(' AND ')}`;
    }

    query += ' RETURNING *';

    return query;
  }
}

/**
 * 创建查询构建器
 */
export function createQueryBuilder(): QueryBuilder {
  return new PostgresQueryBuilder();
}

/**
 * 便捷的查询函数（类似 Supabase 的 from() 方法）
 */
export function from(table: string): QueryBuilder {
  return new PostgresQueryBuilder().from(table);
}
