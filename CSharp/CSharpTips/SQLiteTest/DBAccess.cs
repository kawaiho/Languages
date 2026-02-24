using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Data.SQLite;
using System.IO;
using SQLiteTest.TableModel;
using System.Data;

namespace SQLiteTest
{
    /// <summary>
    /// データベース操作
    /// </summary>
    public class DBAccess
    {
        public string DBFileName { get; set; }

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dbFileName">データベースファイル名</param>
        public DBAccess(string dbFileName)
        {
            DBFileName = dbFileName;
        }

        /// <summary>
        /// テーブルを作成します
        /// </summary>
        /// <returns></returns>
        /// <remarks>DBファイルがない場合は作成します</remarks>
        public int CreateTable()
        {
            int cmdRes = 0;
            StringBuilder sb = new StringBuilder();
            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                // DBをオープン
                // ⇒該当のDBが存在しない場合、このタイミングで作成される
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //テーブル削除
                        sb.Clear();
                        sb.Append(" DROP TABLE IF EXISTS [MEMBER]");
                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        sb.Clear();
                        sb.Append(" DROP TABLE IF EXISTS [STORE]");
                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        //MEMBERテーブル作成
                        sb.Clear();
                        sb.Append(" CREATE TABLE [MEMBER] (");
                        sb.Append(" [NO] INTEGER NOT NULL DEFAULT '0' UNIQUE,");
                        sb.Append(" [NAME] TEXT NOT NULL,");
                        sb.Append(" [AGE] INTEGER NOT NULL DEFAULT '0',");
                        sb.Append(" [STORE_CD] TEXT,");
                        sb.Append(" [FLAG] BOOLEAN NOT NULL DEFAULT 'TRUE',");
                        sb.Append(" PRIMARY KEY([NO])");
                        sb.Append(" )");

                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        //STOREテーブル作成
                        sb.Clear();
                        sb.Append(" CREATE TABLE [STORE] (");
                        sb.Append(" [STORE_CD] VARCHAR(10) NOT NULL UNIQUE,");
                        sb.Append(" [STORE_NAME] VARCHAR(30),");
                        sb.Append(" [OPEN_DATE] DATETIME,");
                        sb.Append(" [NUM_TEMP] NUMERIC,");
                        sb.Append(" [REAL_TEMP] REAL,");
                        sb.Append(" [BLOB_TEMP] BLOB,");
                        sb.Append(" PRIMARY KEY([STORE_CD])");
                        sb.Append(" )");

                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// メンバーのレコードを作成します
        /// </summary>
        /// <param name="member"></param>
        /// <returns></returns>
        public int InsertMemeber(Member member)
        {
            int cmdRes = 0;

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //データ追加
                        cmd.CommandText = "INSERT INTO MEMBER(NO, NAME, AGE, STORE_CD, FLAG) VALUES(@NO, @NAME, @AGE, @STORE_CD, @FLAG)";

                        // パラメータセット
                        cmd.Parameters.Add("NO", System.Data.DbType.Int64).Value = member.No;
                        cmd.Parameters.Add("NAME", System.Data.DbType.String).Value = member.Name;
                        cmd.Parameters.Add("AGE", System.Data.DbType.Int64).Value = member.Age;
                        cmd.Parameters.Add("STORE_CD", System.Data.DbType.String).Value = member.StoreCd;
                        cmd.Parameters.Add("FLAG", System.Data.DbType.Boolean).Value = member.Flag;

                        cmdRes = cmd.ExecuteNonQuery();
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// ストアのレコードを作成します
        /// </summary>
        /// <param name="store"></param>
        /// <returns></returns>
        public int InsertStore(Store store)
        {
            int cmdRes = 0;
            string sql = string.Empty;

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //データ追加
                        sql = "INSERT INTO STORE(STORE_CD, STORE_NAME, OPEN_DATE, NUM_TEMP, REAL_TEMP, BLOB_TEMP)";
                        sql = sql + " VALUES(@STORE_CD, @STORE_NAME, @OPEN_DATE, @NUM_TEMP, @REAL_TEMP, @BLOB_TEMP)";

                        cmd.CommandText = sql;

                        // パラメータセット
                        cmd.Parameters.Add("STORE_CD", System.Data.DbType.String).Value = store.StoreCd;
                        cmd.Parameters.Add("STORE_NAME", System.Data.DbType.String).Value = store.StoreName;
                        cmd.Parameters.Add("OPEN_DATE", System.Data.DbType.DateTime).Value = store.OpenDate;
                        cmd.Parameters.Add("NUM_TEMP", System.Data.DbType.Int32).Value = store.NumTemp;
                        cmd.Parameters.Add("REAL_TEMP", System.Data.DbType.Double).Value = store.RealTemp;
                        cmd.Parameters.Add("BLOB_TEMP", System.Data.DbType.Binary).Value = store.BlobTemp;

                        cmdRes = cmd.ExecuteNonQuery();
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// メンバーのレコードを作成します
        /// </summary>
        /// <param name="member"></param>
        /// <returns></returns>
        public int UpdateMemeber(Member member)
        {
            int cmdRes = 0;
            StringBuilder sb = new StringBuilder();
            sb.Append(" UPDATE MEMBER");
            sb.Append(" SET");
            sb.Append("  NAME = @NAME");
            sb.Append(" ,AGE = @AGE");
            sb.Append(" ,STORE_CD = @STORE_CD");
            sb.Append(" ,FLAG = @FLAG");
            sb.Append(" WHERE NO = @NO");

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //データ追加
                        cmd.CommandText = sb.ToString();

                        // パラメータセット
                        cmd.Parameters.Add("NO", System.Data.DbType.Int64).Value = member.No;
                        cmd.Parameters.Add("NAME", System.Data.DbType.String).Value = member.Name;
                        cmd.Parameters.Add("AGE", System.Data.DbType.Int64).Value = member.Age;
                        cmd.Parameters.Add("STORE_CD", System.Data.DbType.String).Value = member.StoreCd;
                        cmd.Parameters.Add("FLAG", System.Data.DbType.Boolean).Value = member.Flag;

                        cmdRes = cmd.ExecuteNonQuery();
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// MEMBERのレコードを削除します
        /// </summary>
        /// <param name="no"></param>
        /// <remarks>noが指定ありの場合は、指定noのレコードのみ削除</remarks>
        /// <returns></returns>
        public int DeleteMemeber(int? no = null)
        {
            int cmdRes = 0;
            //SQL文
            string sql = "";
            string baseSql = "DELETE FROM MEMBER ";
            string where = "WHERE NO = @NO";

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        if(no != null)
                        {
                            // パラメータセット
                            var paramNo = new SQLiteParameter("@NO", System.Data.DbType.Int32);
                            paramNo.Value = no;
                            sql = baseSql + where;
                            cmd.Parameters.Add(paramNo);
                        }
                        else
                        {
                            sql = baseSql;
                        }

                        //実行
                        cmd.CommandText = sql;
                        cmdRes = cmd.ExecuteNonQuery();
                    }

                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// 指定のテーブルのレコードをすべて削除します
        /// </summary>
        /// <returns></returns>
        public int DeleteRecord(string tableName)
        {
            int cmdRes = 0;
            //SQL文
            string sql = "DELETE FROM " + tableName; ;

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //実行
                        cmd.CommandText = sql;
                        cmdRes = cmd.ExecuteNonQuery();
                    }

                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        /// <summary>
        /// データを抽出する
        /// </summary>
        /// <param name="tableName"></param>
        /// <returns></returns>
        public DataTable SelectTableData(string tableName)
        {
            DataTable tbl = new DataTable();

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                using(SQLiteCommand cmd = connection.CreateCommand())
                {
                    //SQL文
                    string sql = "SELECT * FROM " + tableName;

                    //実行
                    cmd.CommandText = sql;

                    using(var reader = cmd.ExecuteReader())
                    {
                        //DataReaderをDataTableに読み込む。
                        tbl.Load(reader);
                    }
                }
                connection.Close();
            }

            return tbl;
        }

        /// <summary>
        /// テーブルと列情報を抽出する
        /// </summary>
        /// <param name="tableName"></param>
        /// <returns></returns>
        public List<TableInfo> SelectDBInfo()
        {
            DataTable table = new DataTable();
            DataTable colTbl = new DataTable();
            TableInfo tableInfo;
            List<TableInfo> tableInfoList = new List<TableInfo>();

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                using(SQLiteCommand cmd = connection.CreateCommand())
                {
                    //テーブル情報取得
                    string sql = "select name from sqlite_master where type='table' order by name";
                    cmd.CommandText = sql;

                    using(var reader = cmd.ExecuteReader())
                    {
                        //DataReaderをDataTableに読み込む。
                        table.Load(reader);
                    }

                    DataRow[] rows = table.Select(null, "name ASC");
                    DataTable tableSort = table.Clone();

                    foreach(DataRow row in rows)
                    {
                        tableSort.ImportRow(row);
                    } 

                    // テーブルの件数分
                    for(var i=0; i< tableSort.Rows.Count; i++)
                    {
                        //列情報取得
                        string tableName = tableSort.Rows[i].ItemArray[0].ToString();
                        string sql2 = string.Format("PRAGMA TABLE_INFO({0})", tableName);
                        cmd.CommandText = sql2;

                        using(var reader = cmd.ExecuteReader())
                        {
                            //DataReaderをDataTableに読み込む。
                            colTbl.Load(reader);
                        }

                        for(var j = 0; j < colTbl.Rows.Count; j++)
                        {
                            tableInfo = new TableInfo();
                            tableInfo.TableName = tableName;
                            tableInfo.Cid = (Int64)colTbl.Rows[j]["cid"];
                            tableInfo.ColumnName = colTbl.Rows[j]["name"].ToString();
                            tableInfo.Type = colTbl.Rows[j]["type"].ToString();
                            tableInfo.NotNull = (Int64)colTbl.Rows[j]["notnull"];
                            tableInfo.Dflt_value = colTbl.Rows[j]["dflt_value"].ToString();
                            tableInfo.Pk = (Int64)colTbl.Rows[j]["pk"];

                            tableInfoList.Add(tableInfo);
                        }

                        colTbl.Rows.Clear();
                    }

                }
                connection.Close();
            }

            return tableInfoList;
        }

        /// <summary>
        /// すべてのテーブルに対して同じSQLを連続実行する
        /// </summary>
        /// <param name="tableName"></param>
        /// <returns></returns>
        public List<SelectInfo> RunSQL(string runSQL)
        {
            DataTable table = new DataTable();
            DataTable colTbl = new DataTable();
            SelectInfo selectInfo;
            List<SelectInfo> selectInfoList = new List<SelectInfo>();

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                using(SQLiteCommand cmd = connection.CreateCommand())
                {
                    //テーブル情報取得
                    string sql = "select name from sqlite_master where type='table' order by name";
                    cmd.CommandText = sql;

                    using(var reader = cmd.ExecuteReader())
                    {
                        //DataReaderをDataTableに読み込む。
                        table.Load(reader);
                    }

                    // テーブルの件数分
                    for(var i = 0; i < table.Rows.Count; i++)
                    {
                        //列情報取得
                        string tableName = table.Rows[i].ItemArray[0].ToString();
                        string sql2 = string.Format(runSQL, tableName);
                        cmd.CommandText = sql2;

                        using(var reader = cmd.ExecuteReader())
                        {
                            //DataReaderをDataTableに読み込む。
                            colTbl.Load(reader);
                        }

                        for(var j = 0; j < colTbl.Rows.Count; j++)
                        {
                            selectInfo = new SelectInfo();
                            selectInfo.TableName = tableName;
                            selectInfo.Value1 = colTbl.Rows[j][0].ToString();

                            selectInfoList.Add(selectInfo);
                        }

                        colTbl.Rows.Clear();
                    }

                }
                connection.Close();
            }

            return selectInfoList;
        }

    }
}
