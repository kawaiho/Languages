using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 予算単位検索画面用コントローラー
    /// </summary>
    public class L0902Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <remarks>パラメータは予算単位（BUDGET_UM）、集約予算単位(TOP_BUDGET)、絞り込み区分(SELECT_KB)を受け付けます。
        /// 絞り込み区分(SELECT_KB):SystemConst.SELECT_KB</remarks>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0902Model model, [Bind(Include = "BUDGET_UM, TOP_BUDGET, SELECT_KB")] L0902Model.L0902Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0902Model.L0902Query)query;
                    // 検索結果をセッションから取得する。
                    if (Session[SystemConst.SESSION_KEY.L0902_RESULT] != null)
                        model.Result = (L0902Model.L0902Result)Session[SystemConst.SESSION_KEY.L0902_RESULT];
                }
                else
                {
                    this.Clear(model);
                    if (!string.IsNullOrWhiteSpace(param.BUDGET_UM))
                        model.Query.BUDGET_UM = param.BUDGET_UM;
                    if (!string.IsNullOrWhiteSpace(param.TOP_BUDGET))
                        model.Query.TOP_BUDGET = param.TOP_BUDGET;
                    if (!string.IsNullOrWhiteSpace(param.SELECT_KB))
                        model.Query.SELECT_KB = param.SELECT_KB;
                }
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 選択ＯＫ
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Commit(L0902Model model)
        {
            string bugdetName = string.Empty;
            if (Session[SystemConst.SESSION_KEY.L0902_RESULT] != null)
            {
                L0902Model.L0902Result result = (L0902Model.L0902Result)Session[SystemConst.SESSION_KEY.L0902_RESULT];
                var ret = result.Table.AsEnumerable().FirstOrDefault(r => r[model.Result.ROWKEY.Name].ToString() == model.Query.O_BUDGET_UM);
                if (ret != null) bugdetName = ret[model.Result.DEP_NAME.Name].ToString();
            }
            string param = String.Format("?{0}={1}&{2}={3}", SystemConst.QUERYSTRING_KEY.BUDGET_UM, model.Query.O_BUDGET_UM, SystemConst.QUERYSTRING_KEY.BUDGET_NAME, bugdetName);
            return Back(model, param);
        }

        /// <summary>
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0902Model model = new L0902Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0902Model;
                }
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Commit", SystemConst.HEADER_BUTTON.OK);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                base.OnActionExecuted(filterContext);
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// クリア
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Clear(L0902Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string selectKb = model.Query.SELECT_KB;
                model.Query = new L0902Model.L0902Query();
                model.Result = new L0902Model.L0902Result();
                model.Query.SELECT_KB = selectKb;
                // 適用開始期間の開始に当年度開始日を設定する。
                model.Query.TOP_BUDGET_APPLY_PERIOD_FROM = model.Query.APPLY_PERIOD_FROM = GetCurrentDate();
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isValidation"></param>
        /// <returns></returns>
        public ActionResult Search(L0902Model model, bool isValidation = true)
        {
            try
            {
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                L0902Transaction st = new L0902Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0902_RESULT] = model.Result;
                return View("Index", model);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return View("Index", model);
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0902Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0902Transaction st = new L0902Transaction(this.Dao);
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                this.errorModels = new ErrorModels();
                if (this.SearchValidation(model, st)) st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = model.Query.TotalCount });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="tran">トランザクションクラス</param>
        /// <returns>true:OK false:NG</returns>
        private bool SearchValidation(L0902Model model, L0902Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                // 日付チェック
                DateTime dt;
                if (!string.IsNullOrWhiteSpace(model.Query.APPLY_PERIOD_FROM) && !DateTime.TryParseExact(model.Query.APPLY_PERIOD_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out dt))
                    SetError("Query.APPLY_PERIOD_FROM", SystemConst.MESSAGE_ID.W1129, "予算単位　適用開始期間　開始");
                if (!string.IsNullOrWhiteSpace(model.Query.APPLY_PERIOD_TO) && !DateTime.TryParseExact(model.Query.APPLY_PERIOD_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out dt))
                    SetError("Query.APPLY_PERIOD_TO", SystemConst.MESSAGE_ID.W1129, "予算単位　適用開始期間　終了");
                if (!string.IsNullOrWhiteSpace(model.Query.TOP_BUDGET_APPLY_PERIOD_FROM) && !DateTime.TryParseExact(model.Query.TOP_BUDGET_APPLY_PERIOD_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out dt))
                    SetError("Query.TOP_BUDGET_APPLY_PERIOD_FROM", SystemConst.MESSAGE_ID.W1129, "集約予算単位　適用開始期間　開始");
                if (!string.IsNullOrWhiteSpace(model.Query.TOP_BUDGET_APPLY_PERIOD_TO) && !DateTime.TryParseExact(model.Query.TOP_BUDGET_APPLY_PERIOD_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out dt))
                    SetError("Query.TOP_BUDGET_APPLY_PERIOD_TO", SystemConst.MESSAGE_ID.W1129, "集約予算単位　適用開始期間　終了");
                // 入力エラーがある場合
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0902Model.L0902Result();
                    return false;
                }
                return true;
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 検索条件に必要なセッション情報をセット
        /// </summary>
        private void SetQuerySessionInfo(L0902Model model)
        {
            //セッション情報をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                model.Query.CurrentYear = Session.GetBatch().CurrentYear;
        }

        /// <summary>
        /// 当年度開始日を取得
        /// </summary>
        /// <returns></returns>
        private string GetCurrentDate()
        {
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            return string.Format("{0}/04/01", batModel.CurrentYear);
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0902Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0902Transaction st = new L0902Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0902);
                // 必要なセッション情報をモデルにセット
                this.SetQuerySessionInfo(model);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0902_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0902Model.L0902Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0902Model.L0902Result)Session[SystemConst.SESSION_KEY.L0902_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0902).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
                return new EmptyResult();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        #endregion

    }
}