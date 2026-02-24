using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace EntityClassCodeGenerator
{
    /// <summary>
    /// データベースアクセスクラス
    /// </summary>
    internal class DatabaseAccessorSQLServer : IDataAccessor
    {
        string _connectionString = string.Empty;

        public DatabaseAccessorSQLServer()
        {
            _connectionString = ConfigurationManager.ConnectionStrings["sqlserver"].ConnectionString;
        }

        /// <summary>
        /// カラム情報を取得する。
        /// </summary>
        /// <param name="sql">SQL</param>
        /// <returns>列情報が設定されたDataTable</returns>
        public DataTable GetTableSchema(string sql)
        {
            DataTable result = null;

            // データベースに接続
            using (var connection = new SqlConnection(_connectionString))
            {
                connection.Open();
                using (var command = new SqlCommand())
                {
                    command.Connection = connection;
                    command.CommandType = CommandType.Text;

                    // 対象テーブルの全カラムを選択するSQLを設定
                    command.CommandText = sql;
                    var dataAdapter = new SqlDataAdapter(command);

                    // 列情報のみ取得
                    var dataSet = new DataSet();
                    dataAdapter.FillSchema(dataSet, SchemaType.Source);

                    // テーブルの結果を戻り値に設定する
                    if (dataSet.Tables.Count > 0)
                    {
                        result = dataSet.Tables[0];
                    }
                }
                connection.Close();
            }
            return result;
        }

        /// <summary>
        /// テーブル名／ビュー名を条件にカラム情報を取得する。
        /// </summary>
        /// <param name="schema">スキーマ</param>
        /// <param name="tableName">テーブル名</param>
        /// <returns>列情報が設定されたDataTable</returns>
        public DataTable GetTableSchema(string schema, string tableName)
        {
            return GetTableSchema($"SELECT * FROM {schema}.{tableName}");
        }

        /// <summary>
        /// テーブル／ビューのデータを取得する。
        /// </summary>
        /// <param name="sql">SQL文字列</param>
        /// <returns>取得したデータを格納したDataTable</returns>
        public DataTable GetTableData(string sql)
        {
            DataTable result = new DataTable();

            // データベースに接続
            using (var connection = new SqlConnection(_connectionString))
            {
                connection.Open();
                using (var command = new SqlCommand())
                {
                    command.Connection = connection;
                    command.CommandType = CommandType.Text;

                    // 対象テーブルの全カラムを選択するSQLを設定
                    command.CommandText = sql;
                    var dataAdapter = new SqlDataAdapter(command);

                    // データ取得
                    dataAdapter.Fill(result);
                }
                connection.Close();
            }
            return result;
        }

        /// <summary>
        /// スキーマの一覧を取得する。
        /// </summary>
        /// <returns>スキーマ名のリスト</returns>
        public List<string> GetSchemas()
        {
            // システムカタログビューのsys.schemasからスキーマの一覧を取得
            // スキーマ名が「INFORMATION_SCHEMA」「db_～」「guest」「sys」は除く
            string sql = $@"
                SELECT schemas.name FROM sys.schemas
                WHERE schemas.name != 'INFORMATION_SCHEMA'
                AND schemas.name NOT LIKE 'db[_]%'
                AND schemas.name != 'guest'
                AND schemas.name != 'sys'
                ORDER BY schemas.name";

            // スキーマ一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["name"].ToString();
                result.Add(name);
            }
            return result;
        }

        /// <summary>
        /// テーブルの一覧を取得する。
        /// </summary>
        /// <param name="schema">スキーマ名</param>
        /// <returns>テーブル名のリスト</returns>
        public List<string> GetTables(string schema)
        {
            string sql = $@"
                SELECT tables.name FROM sys.tables
                WHERE SCHEMA_NAME(tables.schema_id) = '{schema}'
                ORDER BY tables.name
                ";

            // テーブル一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["name"].ToString();
                result.Add(name);
            }
            return result;
        }

        /// <summary>
        /// ビューの一覧を取得する。
        /// </summary>
        /// <param name="schema">スキーマ名</param>
        /// <returns>ビュー名のリスト</returns>
        public List<string> GetViews(string schema)
        {
            string sql = $@"
                SELECT views.name FROM sys.views
                WHERE SCHEMA_NAME(views.schema_id) = '{schema}'
                ORDER BY views.name
                ";

            // ビュー一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["name"].ToString();
                result.Add(name);
            }
            return result;
        }

        /// <summary>
        /// テーブル・列のコメントを取得する。
        /// </summary>
        /// <returns>コメント情報が設定されたDataTable</returns>
        public DataTable GetComments(string schema, string tableName)
        {
            string sql = $@"
                SELECT
                    S.NAME AS SCHEMA_NAME
                  , T.NAME AS TABLE_NAME
                  , EP_T.VALUE AS TABLE_JNAME
                  , C.COLUMN_ID
                  , C.NAME AS COLUMN_NAME
                  , EP_C.VALUE AS COLUMN_JNAME
                FROM
                  SYS.SCHEMAS S 
                  INNER JOIN SYS.TABLES T 
                    ON T.SCHEMA_ID = S.SCHEMA_ID 
                  INNER JOIN SYS.COLUMNS C 
                    ON C.OBJECT_ID = T.OBJECT_ID 
                  LEFT JOIN SYS.EXTENDED_PROPERTIES EP_T 
                    ON EP_T.MAJOR_ID = T.OBJECT_ID 
                    AND EP_T.MINOR_ID = 0
                    AND EP_T.NAME = 'MS_DESCRIPTION' 
                  LEFT JOIN SYS.EXTENDED_PROPERTIES EP_C 
                    ON EP_C.MAJOR_ID = C.OBJECT_ID 
                    AND EP_C.MINOR_ID = C.COLUMN_ID 
                    AND EP_C.NAME = 'MS_DESCRIPTION' 
                WHERE
                      S.NAME = '{schema}' 
                  AND T.NAME = '{tableName}'
                ORDER BY
                  C.COLUMN_ID
                ";

            // スキーマ一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            return dataTable;
        }

    }
}
