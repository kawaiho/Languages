using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 固定資産登録準備コントローラー
    /// </summary>
    public class L0405Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0405Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // 最初のロード時はnull。それ以外は有り
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                    // 最初のロード時
                    return Clear(model);
                else
                {
                    // 画面遷移先から戻った時
                    // クエリを戻す
                    model.Query = (L0405Model.L0405Query)query;
                    L0405Transaction st = new L0405Transaction(this.Dao);
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0904:
                            // 稟議決裁検索
                            //前回の検索結果を復元する。
                            if (Session[SystemConst.SESSION_KEY.L0405_RESULT] != null)
                                model.Result = (L0405Model.L0405Result)Session[SystemConst.SESSION_KEY.L0405_RESULT];
                            model.Query.APPROVAL_NO = Request.Params["APPROVAL_NO"] ?? model.Query.APPROVAL_NO;
                            model.Query.APPROVAL_BNO = Request.Params["APPROVAL_BNO"] ?? model.Query.APPROVAL_BNO;
                            model.Query.SUBJECT_NAME = st.GetSubjectName(model.Query.APPROVAL_NO, model.Query.APPROVAL_BNO);
                            break;
                        case SystemConst.SCREEN_ID.L0406:
                            // 固定資産メンテナンス
                            // 再検索
                            Search(model);
                            break;
                    }
                    return View("Index", model);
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
        public ActionResult Clear(L0405Model model)
        {
            LogUtil.MethodStart();
            try
            {
                model.Query = new L0405Model.L0405Query();
                model.Result = new L0405Model.L0405Result();
                Session.Remove(SystemConst.SESSION_KEY.L0405_RESULT);
                //検索条件を履歴に退避する。(これがないと戻った時にBaseControllerでエラーになる）
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                // 非表示列の設定
                L0405Transaction st = new L0405Transaction(this.Dao);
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
        /// 画面遷移します
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0405Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                        l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0904Q);
                        break;
                    case SystemConst.SCREEN_ID.L0406:
                        // 固定資産メンテナンス画面
                        L0406Model.L0406Query l0406Q = new L0406Model.L0406Query();
                        l0406Q.ASSETS_NO = model.Query.ASSETS_NO;
                        l0406Q.REVISION = model.Query.REVISION;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0406Q);
                        break;
                }
                return redirect;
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
        /// 追加
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Add(L0405Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0405Transaction st = new L0405Transaction(this.Dao);
                // 入力チェック
                if (CheckForAdd(model))
                {
                    // セッション．バッチ情報を取得
                    BatchModel batModel = new BatchModel();
                    if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                        batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
                    // トランザクション
                    model.Query.CCN = SystemConst.CCN_DEFAULT;
                    model.Query.INSERT_ID = Session.GetUser().UserUid;
                    model.Query.PLAN_BUMON_CODE = Session.GetUser().OrganizationCode.Substring(0, 5);
                    model.Query.PLAN_BUMON_NAME = st.GetBudgetName(batModel.CurrentYear, Session.GetUser().OrganizationCode.Substring(0, 5));
                    st.Add(model);
                    model.Query.ADD_COUNT = string.Empty;
                    //バックアップ
                    Session.GetHistory().BackUp(model.ScreenId, model.Query);
                    Session[SystemConst.SESSION_KEY.L0405_RESULT] = model.Result;
                    MessageModel msg = null;
                    //正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0061, model.Result.UpdateCount.ToString());
                    ViewData.SetOnLoadMessage(msg);
                }
                Search(model);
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
        /// 追加時の入力チェック
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>入力エラー無しならTRUE</returns>
        public bool CheckForAdd(L0405Model model)
        {
            LogUtil.MethodStart();
            L0405Transaction st = new L0405Transaction(this.Dao);
            // 必須チェック
            if (string.IsNullOrEmpty(model.Query.ADD_COUNT))
                SetError("Query.ADD_COUNT", SystemConst.MESSAGE_ID.W1104, "固定資産追加件数");
            if (string.IsNullOrEmpty(model.Query.ASSETS_NAME))
                SetError("Query.ASSETS_NAME", SystemConst.MESSAGE_ID.W1104, "固定資産名");
            if (string.IsNullOrEmpty(model.Query.APPROVAL_NO))
                SetError("Query.APPROVAL_NO", SystemConst.MESSAGE_ID.W1104, "稟議決裁番号");
            if (string.IsNullOrEmpty(model.Query.APPROVAL_BNO))
                SetError("Query.APPROVAL_BNO", SystemConst.MESSAGE_ID.W1104, "稟議枝番");
            // バイト数チェック
            if (ValidateUtil.LenB(model.Query.ADD_COUNT) > 2)
                SetError("Query.ADD_COUNT", SystemConst.MESSAGE_ID.W1102, "固定資産追加件数", "2");
            if (ValidateUtil.LenB(model.Query.ASSETS_NAME) > 48)
                SetError("Query.ASSETS_NAME", SystemConst.MESSAGE_ID.W1102, "固定資産名", "48");
            if (ValidateUtil.LenB(model.Query.REMARKS) > 50)
                SetError("Query.REMARKS", SystemConst.MESSAGE_ID.W1102, "備考", "50");
            // 存在チェック
            if (!string.IsNullOrEmpty(model.Query.APPROVAL_NO) && !string.IsNullOrEmpty(model.Query.APPROVAL_BNO)
                && string.IsNullOrEmpty(st.GetSubjectName(model.Query.APPROVAL_NO, model.Query.APPROVAL_BNO)))
            {
                SetError("Query.APPROVAL_NO", SystemConst.MESSAGE_ID.W1103, "稟議決裁番号");
                SetError("Query.APPROVAL_BNO", SystemConst.MESSAGE_ID.W1103, "稟議枝番");
            }
            // 入力エラーがある場合
            if (errorModels.MsgInfo.Count > 0)
            {
                errorModels.MsgKbn = MsgType.E.ToString();
                SaveError();
                model.Result = new L0405Model.L0405Result();
                return false;
            }
            return true;
        }

        /// <summary>
        /// 検索
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全てのデータを取得するかどうか</param>
        /// <returns>ActionResult</returns>
        /// <remarks>ページングで呼ばれる為、必要</remarks>
        public ActionResult Search(L0405Model model, bool isAll = false)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0405Transaction st = new L0405Transaction(this.Dao);
                st.Search(model, isAll);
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
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Download(L0405Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0405Transaction st = new L0405Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0405);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0405_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0405Model.L0405Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0405Model.L0405Result)Session[SystemConst.SESSION_KEY.L0405_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0405).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.Result, title);
                return File(bs, "application/excel", string.Format("project_{0}_{1}.xlsx", Session.GetUser().UserCode, DateTime.Now.ToString()));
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
        /// 案件名称を返します
        /// </summary>
        /// <param name="approval_no">稟議決裁番号</param>
        /// <param name="approval_bno">稟議枝番</param>
        /// <returns>案件名称</returns>
        public ActionResult GetSubjectName(string approval_no, string approval_bno)
        {
            L0405Transaction st = new L0405Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approval_no, approval_bno);
            return Json(new { name = subjectName });
        }

        #endregion

    }
}