using System.Collections.Generic;
using System.Configuration;
using System.Data;
using Oracle.ManagedDataAccess.Client;

namespace EntityClassCodeGenerator
{
    /// <summary>
    /// データベースアクセスクラス
    /// </summary>
    internal class DatabaseAccessorOracle : IDataAccessor
    {
        string _connectionString = string.Empty;

        public DatabaseAccessorOracle()
        {
            _connectionString = ConfigurationManager.ConnectionStrings["oracle"].ConnectionString;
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
            using (var connection = new OracleConnection(_connectionString))
            {
                connection.Open();
                using (var command = new OracleCommand())
                {
                    command.Connection = connection;
                    command.CommandType = CommandType.Text;

                    // 対象テーブルの全カラムを選択するSQLを設定
                    command.CommandText = sql;
                    var dataAdapter = new OracleDataAdapter(command);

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
            using (var connection = new OracleConnection(_connectionString))
            {
                connection.Open();
                using (var command = new OracleCommand())
                {
                    command.Connection = connection;
                    command.CommandType = CommandType.Text;

                    // 対象テーブルの全カラムを選択するSQLを設定
                    command.CommandText = sql;
                    var dataAdapter = new OracleDataAdapter(command);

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
                SELECT USERNAME FROM DBA_USERS
                WHERE 1 = 1 
                  AND ACCOUNT_STATUS = 'OPEN'
                  AND USERNAME NOT LIKE 'SYS%'
                ORDER BY USERNAME";

            // スキーマ一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["USERNAME"].ToString();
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
                SELECT TABLE_NAME FROM ALL_TABLES
                WHERE 1 = 1 
                  AND OWNER = '{schema}'
                ORDER BY TABLE_NAME
                ";

            // テーブル一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["TABLE_NAME"].ToString();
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
                SELECT VIEW_NAME FROM ALL_VIEWS 
                WHERE 1 = 1 
                  AND OWNER = '{schema}'
                ORDER BY VIEW_NAME
                ";

            // ビュー一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            // 取得した結果を戻り値に設定する
            List<string> result = new List<string>();
            foreach (DataRow row in dataTable.Rows)
            {
                var name = row["VIEW_NAME"].ToString();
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
                   T.TABLE_NAME
                  ,TC.COMMENTS AS TABLE_JNAME
                  ,C.COLUMN_ID
                  ,C.COLUMN_NAME
                  ,CC.COMMENTS AS COLUMN_JNAME
                FROM
                  ALL_TABLES T 
                  INNER JOIN ALL_TAB_COLUMNS C 
                     ON T.OWNER = C.OWNER 
                    AND T.TABLE_NAME = C.TABLE_NAME 
                  INNER JOIN ALL_TAB_COMMENTS TC 
                     ON T.OWNER = TC.OWNER 
                    AND T.TABLE_NAME = TC.TABLE_NAME 
                  INNER JOIN ALL_COL_COMMENTS CC 
                     ON T.OWNER = CC.OWNER 
                    AND T.TABLE_NAME = CC.TABLE_NAME 
                    AND C.COLUMN_NAME = CC.COLUMN_NAME 
                WHERE 1 = 1 
                  AND T.OWNER = '{schema}'
                  AND T.TABLE_NAME = '{tableName}'
                ORDER BY
                    T.TABLE_NAME
                  , C.COLUMN_ID
                ";

            // スキーマ一覧のデータを取得する
            DataTable dataTable = GetTableData(sql);

            return dataTable;
        }

    }
}
