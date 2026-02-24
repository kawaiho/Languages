using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 検収状況照会コントローラ
    /// </summary>
    public class L0302Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <remarks>パラメータは伝票番号（ORDER_NUM）を受け付けます。
        /// </remarks>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0302Model model, [Bind(Include = "ORDER_NUM")] L0302Model.L0302Query param)
        {
            LogUtil.MethodStart();
            try
            {
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query != null)
                {
                    model.Query = (L0302Model.L0302Query)query;
                    // 検索結果をセッションから取得する。
                    if (Session[SystemConst.SESSION_KEY.L0302_RESULT] != null)
                        model.Result = (L0302Model.L0302Result)Session[SystemConst.SESSION_KEY.L0302_RESULT];
                    // セッションに保持していた情報で画面表示する。
                    return View("Index", model);
                }
                else
                {
                    // 受け取ったパラメータで検索を行い、画面表示する。
                    model.Query = param;
                    return this.Search(model);
                }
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
        /// クリア
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Clear(L0302Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0302Transaction st = new L0302Transaction(this.Dao);
                model.Query = new L0302Model.L0302Query();
                model.Result = new L0302Model.L0302Result();
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0302_RESULT] = model.Result;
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
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                L0302Model model = new L0302Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0302Model;
                }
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0302Model model)
        {
            try
            {
                L0302Transaction st = new L0302Transaction(this.Dao);
                st.Search(model);
                // バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0302_RESULT] = model.Result;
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
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0302Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0302Transaction st = new L0302Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0302);
                model.Query = (L0302Model.L0302Query)Session.GetHistory().Recovery(model.ScreenId);
                st.Search(model);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0302_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0302Model.L0302Result();
                    else
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0302Model.L0302Result)Session[SystemConst.SESSION_KEY.L0302_RESULT];
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0302).Title;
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