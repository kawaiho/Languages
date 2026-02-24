using System;
using System.Diagnostics;
using System.Web;
using Tisviz.Core.Const;
using Tisviz.Data.Models;

namespace Tisviz.Core.Util
{
    /// <summary>ログ出力用クラス</summary>
    public static class LogUtil
    {
        /// <summary>
        /// ログフォーマット
        /// </summary>
        private static string LOG_FORMAT = "{0} {1}.{2} : {3}";

        /// <summary>
        /// InfoLogLevel出力クラス用文字列 (Web.configから取得、ない場合は"")
        /// </summary>
        private static string infoLogClassName = System.Configuration.ConfigurationManager.AppSettings["InfoLogLevelClass"] != null ?
                                                 System.Configuration.ConfigurationManager.AppSettings["InfoLogLevelClass"].ToString() : "";
        /// <summary>
        /// InfoLogLevel出力クラス名 配列
        /// </summary>
        private static string[] INFO_LOG_CLASS_NAME = infoLogClassName.ToString().Split(',');

        /// <summary>
        /// log4net
        /// </summary>
        private static readonly log4net.ILog logger = log4net.LogManager.GetLogger(System.Reflection.MethodBase.GetCurrentMethod().DeclaringType);

        /// <summary>
        /// デバッグログを出力
        /// </summary>
        /// <param name="logMessage">メッセージ</param>
        public static void WriteLogDebug(string logMessage)
        {
            //一つ前のスタックを取得
            StackFrame callerFrame = new StackFrame(1);
            //メソッド名
            string methodName = string.Empty;
            //クラス名
            string className = string.Empty;

            if (callerFrame != null)
            {
                //メソッド名の取得
                methodName = callerFrame.GetMethod().Name;
                //クラス名の取得
                className = callerFrame.GetMethod().ReflectedType.FullName;
            }
            //ログ出力
            logger.Debug(string.Format(LOG_FORMAT, GetUserId(), className, methodName, logMessage));
        }

        /// <summary>
        /// Infoログを出力
        /// </summary>
        /// <param name="logMessage">メッセージ</param>
        public static void WriteLogInfo(string logMessage)
        {

            //一つ前のスタックを取得
            StackFrame callerFrame = new StackFrame(1);
            //メソッド名
            string methodName = string.Empty;
            //クラス名
            string className = string.Empty;

            if (callerFrame != null)
            {
                //メソッド名の取得
                methodName = callerFrame.GetMethod().Name;
                //クラス名の取得
                className = callerFrame.GetMethod().ReflectedType.FullName;
            }

            //ログ出力
            logger.Info(string.Format(LOG_FORMAT, GetUserId(), className, methodName, logMessage));
        }

        /// <summary>
        /// エラーログを出力
        /// </summary>
        /// <param name="exception">例外情報</param>
        /// <param name="logMessage">メッセージ</param>
        public static void WriteLogError(Exception exception, string logMessage)
        {

            string errorDetail = string.Empty;
            string stackTrace = string.Empty;

            if (exception != null)
            {
                errorDetail = exception.Message;
                stackTrace = exception.StackTrace;
            }

            //エラーログ出力
            logger.Error(GetUserId() + " " + logMessage + Environment.NewLine +
            errorDetail + Environment.NewLine +
            stackTrace);

            //2013.01.10 InnerExceptionの内容も出力するように変更
            if (exception != null && exception.InnerException != null)
            {
                errorDetail = exception.InnerException.Message;
                stackTrace = exception.InnerException.StackTrace;
            }

            //エラーログ出力
            logger.Error(GetUserId() + " " + logMessage + Environment.NewLine +
            errorDetail + Environment.NewLine +
            stackTrace);

        }
        /// <summary>
        /// ログ出力(開始)
        /// </summary>
        public static void WriteStartMethod()
        {
            //一つ前のスタックを取得
            StackFrame callerFrame = new StackFrame(1);
            //メソッド名
            string methodName = string.Empty;
            //クラス名
            string className = string.Empty;

            if (callerFrame != null)
            {
                //メソッド名の取得
                methodName = callerFrame.GetMethod().Name;
                //クラス名の取得
                className = callerFrame.GetMethod().ReflectedType.FullName;
            }

            //?出力ログレベル判定
            if (IsWriteInfo(className))
            {
                //INFOログ出力
                logger.Info(string.Format(LOG_FORMAT, GetUserId(), className, methodName, "開始"));
            }
            else
            {
                //DEBUGログ出力
                //logger.Debug(string.Format(LOG_FORMAT, GetUserId(), className, methodName, "開始"));
            }

        }

        /// <summary>
        /// ログ出力(終了)
        /// </summary>
        public static void WriteEndMethod()
        {
            //一つ前のスタックを取得
            StackFrame callerFrame = new StackFrame(1);
            //メソッド名
            string methodName = string.Empty;
            //クラス名
            string className = string.Empty;

            if (callerFrame != null)
            {
                //メソッド名の取得
                methodName = callerFrame.GetMethod().Name;
                //クラス名の取得
                className = callerFrame.GetMethod().ReflectedType.FullName;
            }

            //?出力ログレベル判定
            if (IsWriteInfo(className))
            {
                //INFOログ出力
                logger.Info(string.Format(LOG_FORMAT, GetUserId(), className, methodName, "終了"));
            }
            else
            {
                //DEBUGログ出力
                //logger.Debug(string.Format(LOG_FORMAT, GetUserId(), className, methodName, "終了"));
            }
        }

        /// <summary>
        /// ユーザ情報の取得
        /// </summary>
        /// <returns>ユーザID(ない場合は空欄)</returns>
        private static string GetUserId()
        {
            //セッション情報からユーザIDの取得
            string userID = string.Empty;
            if (HttpContext.Current != null && HttpContext.Current.Session != null &&
                HttpContext.Current.Session[SystemConst.SESSION_USER] != null)
            {
                //TODO:各自クラス名を変更してユーザIDを取得するよう修正願います。
                userID = ((USER_VIEW)HttpContext.Current.Session[SystemConst.SESSION_USER]).USRID;
            }
            return userID;
        }

        /// <summary>
        /// 出力判定<br/>
        /// 該当するクラスに関して出力判定を行う
        /// </summary>
        /// <param name="className">クラス名</param>
        /// <returns>True：出力する / False:出力しない</returns>
        private static bool IsWriteInfo(string className)
        {

            bool result = false;

            //?クラス名有無判定
            if (!string.IsNullOrEmpty(className))
            {

                //設定がない場合、全てInfoLevelで出力
                if (INFO_LOG_CLASS_NAME.Length == 1 && INFO_LOG_CLASS_NAME[0] == "")
                {
                    //INFO出力
                    result = true;
                }

                //クラス名数分繰り返す
                foreach (string target in INFO_LOG_CLASS_NAME)
                {
                    //?クラス名該当判定
                    if (className.IndexOf(target) > 0)
                    {
                        //INFO出力
                        result = true;
                        break;
                    }
                }
            }
            return result;
        }

    }
}
