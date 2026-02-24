using Oracle.DataAccess.Client;
using Pevewap.Core.Util;
using System;
using System.Collections.Generic;
using System.Data;
using System.Web.Configuration;

namespace Pevewap.Core.Transaction
{
    /// <summary>
    /// トランザクション基底クラス
    /// </summary>
    public class DataAccesObject : IDisposable
    {

        #region フィールド

        private OracleConnection connection;

        private OracleTransaction transaction;

        #endregion

        #region プロパティ

        /// <summary>
        /// ORACLE接続情報
        /// </summary>
        public OracleConnection Conncetion { get { return connection; } }

        /// <summary>
        /// 破棄済みかどうか
        /// </summary>
        public bool IsDisposed { get; private set; }

        #endregion

        #region デストラクタ

        /// <summary>
        /// デストラクタ
        /// </summary>
        ~DataAccesObject()
        {
            Dispose(false);
        }

        /// <summary>
        /// インスタンスを破棄します
        /// </summary>
        public void Dispose()
        {
            Dispose(true);
            GC.SuppressFinalize(this);
        }

        /// <summary>
        /// インスタンスを破棄します
        /// </summary>
        /// <param name="disposing">管理リソースを破棄します</param>
        protected virtual void Dispose(bool disposing)
        {
            if (!IsDisposed)
            {
                if (disposing) Close();
                IsDisposed = true;
            }
        }

        #endregion

        #region メソッド

        /// <summary>
        /// コネクションオープン
        /// </summary>
        public void Open()
        {
            string conStr = WebConfigurationManager.ConnectionStrings["ApplicationServices"].ConnectionString;
            if (connection == null || connection.State == ConnectionState.Closed) {
                connection = new OracleConnection(conStr);
                connection.Open();
            }
        }

        /// <summary>
        /// コネクションクローズ
        /// </summary>
        public void Close()
        {
            if (connection != null)
            {
                try
                {
                    connection.Close();
                    connection.Dispose();
                    connection = null;
                }
                catch (Exception e)
                {
                    LogUtil.Fatal("DBクローズ失敗", e);
                    //何もしない
                }
            }
        }

        /// <summary>
        /// トランザクションを発行する
        /// </summary>
        /// <returns>トランザクション</returns>
        public OracleTransaction BeginTrans()
        {
            LogUtil.MethodStart();
            // TODO
            //if (conn.State == OracleConnectionS)
            //{
            //    _context.Connection.Open();
            //}
            LogUtil.MethodExit();
            transaction =  Conncetion.BeginTransaction();
            return transaction;
        }

        /// <summary>
        /// コミットを発行する
        /// </summary>
        /// <param name="tran">トランザクション</param>
        public void CommitTrans(OracleTransaction tran)
        {
            LogUtil.MethodStart();
            //if (tran.Connection.State == ConnectionState.Open)
            //{
            //    tran.Commit();
            //}
            tran.Commit();
            LogUtil.MethodExit();
        }

        /// <summary>
        /// ロールバックを発行する
        /// </summary>
        /// <param name="tran">トランザクション</param>
        public void RollbackTrans(OracleTransaction tran)
        {
            LogUtil.MethodStart();
            //if (tran.Connection != null && tran.Connection.State == ConnectionState.Open)
            //{
            //    tran.Rollback();
            //}
            try 
	        {	        
		        tran.Rollback();
	        }
	        catch (Exception e)
	        {
                LogUtil.Fatal("ロールバック失敗" , e);
	        }
            LogUtil.MethodExit();       //メソッド終了
        }

        /// <summary>
        /// コネクションをクローズする
        /// </summary>
        public void CloseTrans()
        {
            LogUtil.MethodStart();
            //if (_context.Connection.State == ConnectionState.Open)
            //{
            //    _context.Connection.Close();
            //}
            Conncetion.Close();
            LogUtil.MethodExit();
        }

        /// <summary>
        /// データ検索を行う
        /// </summary>
        /// <param name="sql">SQL文字列</param>
        /// <param name="parameters">SQLパラメータ</param>
        /// <returns>検索結果List</returns>
        public DataTable Select(string sql, List<OracleParameter> parameters )
        {
            return Select(sql, parameters.ToArray());
        }

        /// <summary>
        /// データ検索を行う
        /// </summary>
        /// <param name="sql"></param>
        /// <param name="parameters"></param>
        /// <returns></returns>
        [System.Diagnostics.CodeAnalysis.SuppressMessage("Microsoft.Security", "CA2100:SQL クエリのセキュリティ脆弱性を確認")]
        public DataTable Select(string sql, OracleParameter[] parameters = null)
        {
            LogUtil.MethodStart();
            LogUtil.Debug(string.Format("【SQL】= {0}", sql));
            string param = string.Empty;
            using (var cmd = new OracleCommand(sql, Conncetion))
            {
                cmd.BindByName = true;
                if (parameters != null)
                {
                    foreach (OracleParameter o in parameters)
                    {
                        param += "{ " + o.ParameterName + " = " + o.Value + " }";
                        cmd.Parameters.Add(o);
                    }
                    LogUtil.Debug(string.Format("【PARAMETER】 {0}", param));
                }
                using (var adapter = new OracleDataAdapter(cmd))
                {
                    DataTable table = new DataTable();
                    // 結果取得
                    adapter.Fill(table);
                    LogUtil.MethodExit();
                    return table;
                }
            }
        }

        /// <summary>
        /// 登録、更新、削除を行う
        /// </summary>
        /// <param name="sql">SQL文字列</param>
        /// <param name="parameters">SQLパラメータ</param>
        /// <returns>更新件数</returns>
        /// 
        public int Execute(string sql, List<OracleParameter> parameters)
        {
            return Execute(sql, parameters.ToArray());
        }

        /// <summary>
        /// 登録、更新、削除を行う
        /// </summary>
        /// <param name="sql"></param>
        /// <param name="parameters"></param>
        /// <returns></returns>
        [System.Diagnostics.CodeAnalysis.SuppressMessage("Microsoft.Security", "CA2100:SQL クエリのセキュリティ脆弱性を確認")]
        public int Execute(string sql, OracleParameter[] parameters)
        {
            LogUtil.MethodStart();
            LogUtil.Debug(string.Format("【SQL】= {0}", sql));
            try
            {
                string param = string.Empty;
                using (var cmd = new OracleCommand(sql, Conncetion))
                {
                    cmd.BindByName = true;
                    foreach (OracleParameter o in parameters)
                    {
                        param += "{ " + o.ParameterName + " = " + o.Value + " }";
                        cmd.Parameters.Add(o);
                    }
                    LogUtil.Debug("【PARAMETER】" + param);

                    int ret = cmd.ExecuteNonQuery();
                    LogUtil.MethodExit();
                    return ret;
                }

            }
            catch (Exception)
            {
                throw;
            }
        }

        /// <summary>
        /// 登録、更新、削除を行う
        /// </summary>
        /// <param name="sql">SQL文字列</param>
        /// <param name="parameters">SQLパラメータ</param>
        /// <returns>更新件数</returns>
        [System.Diagnostics.CodeAnalysis.SuppressMessage("Microsoft.Security", "CA2100:SQL クエリのセキュリティ脆弱性を確認")]
        public OracleDataReader ExecuteReader(string sql, OracleParameter[] parameters)
        {
            LogUtil.MethodStart();
            LogUtil.Debug(string.Format("【SQL】 = {0}", sql));
            try
            {
                string param = string.Empty;
                using (var cmd = new OracleCommand(sql, Conncetion))
                {
                    foreach (OracleParameter o in parameters)
                    {
                        param += "{ " + o.ParameterName + " = " + o.Value + " }";
                        cmd.Parameters.Add(o);
                    }
                    LogUtil.Debug(string.Format("【PARAMETER】{0}", param));
                    var reader = cmd.ExecuteReader();
                    LogUtil.MethodExit();
                    return reader;
                }
            }
            catch (Exception)
            {
                throw;
            }
        }

        #endregion

    }
}