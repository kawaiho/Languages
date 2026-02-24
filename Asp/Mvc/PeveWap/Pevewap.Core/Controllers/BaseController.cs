using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Mvc;

namespace Pevewap.Core.Controllers
{
    /// <summary>
    /// コントローラー基底クラス
    /// 全てのコントローラーが必ず継承する
    /// </summary>
    public class BaseController : Controller
    {

        #region フィールド

        /// <summary>
        /// エラー情報
        /// </summary>
        protected ErrorModels errorModels;

        #endregion

        #region プロパティ

        /// <summary>
        /// データアクセスオブジェクト
        /// </summary>
        public DataAccesObject Dao { get; set; }

        #endregion

        #region メソッド

        /// <summary>
        /// アクションメソッドの直前処理
        /// 各画面のアクションメソッドを呼び出す前に、ユーザ認証や共通の初期設定をおこなう
        /// 
        /// </summary>
        /// <param name="filterContext">ActionExecutingContext</param>
        protected override void OnActionExecuting(ActionExecutingContext filterContext)
        {
            //Daoの生成（オープンはしていない）
            this.Dao = new DataAccesObject();
            this.Dao.Open();

            //Ajaxからの処理要求時は抜ける。
            if (Request.IsAjaxRequest()) return;

            //// コントロール名
            string controller = filterContext.RouteData.Values["controller"].ToString();
            // アクション名
            string action = filterContext.RouteData.Values["action"].ToString();

            BaseModel model = (BaseModel)filterContext.ActionParameters["model"];
            model.ScreenId = controller;
 
            //画面共通のメニューボタンの作成
            //--------------------------------------------------------------------------------

            //　画面ヘッダ情報
            var topMenu = new TopMenuModel();

            bool isAdmin = false;
            if (Session[SystemConst.SESSION_KEY.IS_ADM] != null) isAdmin = (bool)Session[SystemConst.SESSION_KEY.IS_ADM];
 
            topMenu.AddButton("Back", "戻る");
            if (model.HeaderType != BaseModel.HEADER_TYPE.Dialog)
            {
                // EXCEL出力用の項目選択に用途が変わったため、誰でも押下可能にする
                topMenu.AddButton("Setup", "項目選択");
                topMenu.AddButton("Setting", "設定");
                topMenu.AddButton("Download", "出力");
            }
            ViewData[SystemConst.VIEWDATA_KEY.TOP_MENU] = topMenu; 

            BaseTransaction commonTrans = new BaseTransaction( this.Dao );
            
            //システム背景色の設定
            ViewData[SystemConst.VIEWDATA_KEY.HEADER_COLOR] = commonTrans.GetDbColorName();

            //画面遷移履歴の初期化
            if (Session[SystemConst.SESSION_KEY.HISTORY] == null) Session[SystemConst.SESSION_KEY.HISTORY] = new BackupHistoryModel();

            //メッセージを取得（セッションに格納）
            if (Session[SystemConst.SESSION_KEY.MESSAGE] == null) Session[SystemConst.SESSION_KEY.MESSAGE] = commonTrans.GetMessages();

            //ユーザ情報の存在有無で不正アクセスチェック
            UserModel user = (UserModel)Session[SystemConst.SESSION_KEY.USER_INFO];

            if (user == null && this.IsSessionCheck(controller, action))
            {
                filterContext.Result = new RedirectResult(string.Format("~/{0}/Timeout", SystemConst.SCREEN_ID.ERROR));
                filterContext.RouteData.Values["controller"] = string.Empty;
                filterContext.RouteData.Values["action"] = string.Empty;
                return;
            }
            
            // モデルのクリア
            ModelState.Clear();

            // エラーモデルの初期化
            errorModels = new ErrorModels();
　
            base.OnActionExecuting(filterContext);
        }


        /// <summary>
        /// ビュー遷移前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            // 監査ログ
            if (filterContext.ActionDescriptor.ActionName == "Download") this.AuditLogFileDownload(filterContext);
            //データベース　クローズ
            Dao.Close();
            errorModels = new ErrorModels();
            base.OnActionExecuted(filterContext);
        }

        /// <summary>
        /// 監査ログ（ファイルダウンロード）
        /// </summary>
        /// <param name="filterContext"></param>
        protected void AuditLogFileDownload(ActionExecutedContext filterContext)
        {
            if (filterContext.Result is System.Web.Mvc.FileResult)
            {
                string reqParamTotalCount = filterContext.HttpContext.Request.Params.Get("Query.TotalCount");
                string url = filterContext.HttpContext.Request.RawUrl;
                string contentType = ((System.Web.Mvc.FileResult)(filterContext.Result)).ContentType;
                string fileDownloadName = ((System.Web.Mvc.FileResult)(filterContext.Result)).FileDownloadName;
                string controllerName = filterContext.ActionDescriptor.ControllerDescriptor.ControllerName;
                int length = ((System.Web.Mvc.FileContentResult)filterContext.Result).FileContents.Length;

                StringBuilder sb = new StringBuilder();
                sb.Append("ファイルダウンロード実行。");
                sb.AppendFormat("FileDownloadName:{0},", fileDownloadName.ToString().Replace("/", "_").Replace(":", "_"));
                sb.AppendFormat("ContentType:{0},", contentType.ToString());
                sb.AppendFormat("Length:{0}byte,", length.ToString());
                sb.AppendFormat("Url:{0},", url.ToString());
                sb.AppendFormat("TotalCount:{0}", reqParamTotalCount.ToString());

                // クライアントUPを取得
                var clientIp = string.Empty;
                var xForwardedFor = Request.ServerVariables["HTTP_X_FORWARDED_FOR"];
                if (!String.IsNullOrEmpty(xForwardedFor))
                    clientIp = xForwardedFor.Split(',').GetValue(0).ToString().Trim();
                else
                    clientIp = Request.UserHostAddress;

                if (clientIp != "::1")
                    clientIp = clientIp.Split(':').GetValue(0).ToString().Trim();

                // ユーザコードを取得
                string userCode = string.Empty;
                UserModel user = Session.GetUser();
                if (user != null) userCode = user.UserCode;

                BaseTransaction tran = new BaseTransaction(Dao);
                tran.InsertAuditLog(clientIp, userCode, controllerName, sb.ToString());
            }        
        }

        /// <summary>
        /// 呼び出し先がセッションチェックを行う必要があるか判定する
        /// </summary>
        /// <param name="controller"></param>
        /// <param name="action"></param>
        /// <returns>True : チェック要 / False : チェック不要 </returns>
        private bool IsSessionCheck(string controller , string action)
        {
            if (controller == SystemConst.SCREEN_ID.ERROR)
                //エラー画面はセッションチェック免除
                return false;
            else if (controller == SystemConst.SCREEN_ID.L0000 && action == "Login")
                //ExchangeUserからの遷移はセッションチェック免除
                return false;
            else
                return true;
        }


        /// <summary>
        /// 画面遷移履歴のいずれかの画面に戻り、検索条件を復元する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="param"></param>
        /// <returns></returns>
        public ActionResult Back(BaseModel model, string param = "")
        {
            //現在の画面で保持したセッション情報を削除
            int keysCount = Session.Keys.Count;
            for (int idxKey = keysCount - 1; 0 <= idxKey; idxKey--)
            {
                string keyName = Session.Keys[idxKey].ToString();
                if (keyName.Contains(string.Format("{0}{1}", SystemConst.SESSION_KEY_PREFIX, model.ScreenId))) Session.Remove(keyName);
            }

            //遷移履歴がないのでメニューに遷移
            var history = Session.GetHistory();
            if (history.Count == 0)
            {
                Response.Redirect(string.Format("~/{0}", SystemConst.SCREEN_ID.L0000), true);
                return null;
            }

            string index = Request.Form.Get("History_BackIndex");
            if (String.IsNullOrEmpty(index))
            {
                //ひとつ前の画面に戻る
                if (history.Peek().ScreenId == model.ScreenId) history.Pop();
            }
            else
            {
                //指定の履歴番号の画面に戻る
                while (history.Count - 1 > Int32.Parse(index))
                    history.Pop();
            }

            //遷移履歴がないのでメニューに遷移
            if (history.Count == 0)
                Response.Redirect(string.Format("~/{0}", SystemConst.SCREEN_ID.L0000), true);
            else
                Response.Redirect(string.Format("~/{0}{1}", history.Peek().ScreenId, param), true);

            return null;
        }

        /// <summary>
        /// エラー情報を追加する
        /// </summary>
        /// <param name="itemName">エラー項目名</param>
        /// <param name="msgId">メッセージID</param>
        /// <param name="msgParams">メッセージパラメータ(省略可)</param>
        protected void SetError(string itemName, string msgId, params string[] msgParams)
        {
            SetError(itemName, msgId, new StringBuilder(), msgParams);
        }

        /// <summary>
        /// エラー情報を追加する
        /// </summary>
        /// <param name="itemName">エラー項目名</param>
        /// <param name="msgId">メッセージID</param>
        /// <param name="appendMsg">追加メッセージ</param>
        /// <param name="msgParams">メッセージパラメータ(省略可)</param>
        protected void SetError(string itemName, string msgId, StringBuilder appendMsg, params string[] msgParams)
        {
            LogUtil.MethodStart();
            try
            {
                MessageModel msgmdl = new MessageModel();
                if (Session[SystemConst.SESSION_KEY.MESSAGE] == null)
                {
                    BaseTransaction commonTrans = new BaseTransaction(this.Dao);
                    msgmdl = commonTrans.GetMessage(msgId, msgParams);
                }
                else if (Session.GetMessageMap().ContainsKey(msgId))
                {
                    MessageModel sessionMsgmdl = Session.GetMessageMap()[msgId];
                    msgmdl.CD = (string)sessionMsgmdl.CD.Clone();
                    msgmdl.LEVEL = (string)sessionMsgmdl.LEVEL.Clone();
                    if (msgParams != null)
                        msgmdl.TEXT = string.Format(sessionMsgmdl.TEXT, msgParams);
                }
                //既に同一の項目名が存在する場合は上書きしない。
                if (!this.errorModels.MsgInfo.ContainsKey(itemName))
                    this.errorModels.MsgInfo.Add(itemName, msgmdl.GetDisplayMessage(appendMsg.ToString()));
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// エラー情報を保存する
        /// </summary>
        protected void SaveError()
        {
            LogUtil.MethodStart();
            try
            {
                IDictionary<string, string> msgInfo = errorModels.MsgInfo;
                StringBuilder sb = new StringBuilder();
                string focusItem = null;
                foreach (var info in msgInfo)
                {
                    if (!string.IsNullOrEmpty(info.Key))
                    {
                        ModelState.AddModelError(info.Key, string.Empty);
                        if (focusItem == null) focusItem = info.Key;
                    }
                    if (!string.IsNullOrEmpty(info.Value))
                    {
                        string tmpInfo = info.Value.Replace("\\N", Environment.NewLine);
                        tmpInfo = tmpInfo.Replace("\\n", Environment.NewLine);
                        sb.Append(Regex.Escape(tmpInfo));
                        sb.Append("<br/>");
                    }
                }
                ViewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE] = sb.ToString();
                ViewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE_TYPE] = errorModels.MsgKbn;
                ViewData[SystemConst.VIEWDATA_KEY.ONLOAD_FOCUS_ITEM] = focusItem;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// エラー画面（システムエラー）に遷移する
        /// </summary>
        protected void RedirectSystemError()
        {
            Response.Redirect(string.Format("~/{0}/SystemError", SystemConst.SCREEN_ID.ERROR), true);
        }

        #endregion

    }
}