using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Diagnostics;
using System.Web;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// ログ出力用クラス
    /// </summary>
    public static class LogUtil
    {

        #region 定数

        /// <summary>
        /// ログ名　監査
        /// </summary>
        private const string LOGGER_NAME_AUDIT = "AuditLogger";

        /// <summary>
        /// ログ名　システム
        /// </summary>
        private const string LOGGER_NAME_SYSTEM = "SystemLogger";

        /// <summary>
        /// ログフォーマット
        /// </summary>
        private static string LOG_FORMAT = "{0} {1}.{2} : {3}";

        #endregion

        #region フィールド

        /// <summary>
        /// システムログ
        /// </summary>
        private static readonly log4net.ILog systemLogger = log4net.LogManager.GetLogger(LOGGER_NAME_SYSTEM);

        /// <summary>
        /// 監査ログ
        /// </summary>
        private static readonly log4net.ILog auditLogger = log4net.LogManager.GetLogger(LOGGER_NAME_AUDIT);

        #endregion

        #region メソッド

        /// <summary>
        /// 監査ログの出力
        /// </summary>
        /// <param name="message"></param>
        public static void WriteAudit(string message)
        {
            auditLogger.Info(message);
        }

        /// <summary>
        /// 監査ログの出力
        /// </summary>
        /// <param name="screenId">機能ID</param>
        /// <param name="message">出力するメッセージ</param>
        /// <param name="clientIp">クライアントIP</param>
        public static void WriteAudit(string screenId, string message, string clientIp)
        {
            String separatedCharctor = ((char)7).ToString();
            auditLogger.Info(clientIp + separatedCharctor + SystemConst.SYSTEM_NAME + separatedCharctor + screenId + separatedCharctor + message);
        }

        /// <summary>
        /// システムログの出力（情報）
        /// </summary>
        /// <param name="message"></param>
        public static void Info(string message)
        {
            systemLogger.Info(message);
        }
        
        /// <summary>
        /// システムログの出力（例外エラー）
        /// </summary>
        /// <param name="e"></param>
        public static void Fatal(Exception e)
        {
            systemLogger.Fatal("例外エラー", e);
        }

        /// <summary>
        /// システムログの出力(例外エラー)
        /// </summary>
        /// <param name="message"></param>
        /// <param name="e"></param>
        public static void Fatal(string message , Exception e)
        {
            systemLogger.Fatal(message, e);
        }

        /// <summary>
        /// システムログの出力(デバッグ)
        /// </summary>
        /// <param name="message"></param>
        public static void Debug(string message)
        {
            systemLogger.Debug(message);
        }

        /// <summary>
        /// ログ出力(開始)
        /// </summary>
        public static void MethodStart(string key = "")
        {   
            //一つ前のスタックを取得
            StackFrame caller = new StackFrame(1);
            WriteMethodAccessLog(caller, "開始[{0}]", key);
        }

        /// <summary>
        /// ログ出力(終了)
        /// </summary>
        public static void MethodExit(string outstr = "")
        {
            //一つ前のスタックを取得
            StackFrame caller = new StackFrame(1);
            WriteMethodAccessLog(caller, "終了[{0}]", outstr);
        }

        /// <summary>
        /// メソッドの開始・終了ログを出力する
        /// </summary>
        /// <param name="caller"></param>
        /// <param name="format"></param>
        /// <param name="key"></param>
        private static void WriteMethodAccessLog(StackFrame caller, string format, string key = "")
        {
            if (caller != null)
            {
                //メソッド名の取得
                string methodName = caller.GetMethod().Name;
                //クラス名の取得
                string className = caller.GetMethod().ReflectedType.FullName;
                systemLogger.Info(string.Format(LOG_FORMAT, GetUserId(), className, methodName, string.Format(format, key)));
            }
            else
                systemLogger.Info(string.Format(LOG_FORMAT, GetUserId(), "unknown", "unknown", string.Format(format, key)));
        }

        /// <summary>
        /// ユーザ情報の取得
        /// </summary>
        /// <returns>ユーザID(ない場合は空欄)</returns>
        private static string GetUserId()
        {
            //セッション情報からユーザIDの取得
            UserModel user =null;
            if (HttpContext.Current != null
                && HttpContext.Current.Session != null
                && HttpContext.Current.Session[SystemConst.SESSION_KEY.USER_INFO] != null)
                user = (UserModel)HttpContext.Current.Session[SystemConst.SESSION_KEY.USER_INFO];
            return (user == null) ? string.Empty : user.UserCode;
        }

        #endregion

    }
}