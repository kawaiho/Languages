using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Configuration;
using System.IO;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 事業計画一覧コントローラ
    /// </summary>
    public class L0101Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0101Model model, L0101Model.L0101Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                    //初回表示
                    return Clear(model, param);
                else
                {
                    model.Query = (L0101Model.L0101Query)query;
                    if (Session[SystemConst.SESSION_KEY.L0101_RESULT] == null)
                    {
                        // ０＜検索結果件数、かつ、検索結果なしの場合は再検索する。
                        if (0 < model.Query.TotalCount)
                            return this.Search(model, false);
                    }
                    else
                    {
                        //前回の検索結果を復元する。
                        model.Result = (L0101Model.L0101Result)Session[SystemConst.SESSION_KEY.L0101_RESULT];
                        // 検索結果のレコード件数と検索結果件数が異なる場合は再検索する。
                        if (model.Result.Table != null && model.Result.Table.Rows.Count != model.Query.TotalCount)
                            return this.Search(model, false);
                    }
                    if (string.IsNullOrEmpty(model.Query.REDIRECT_SCREEN_ID))
                        //検索画面からの結果なしの場合、モデルをそのまま返す。
                        return View("Index", model);
                    else
                    {
                        //検索画面からの結果ありの場合
                        //画面遷移パラメータを検索条件に設定する。
                        if (!string.IsNullOrEmpty(param.BUDGET_UM)) model.Query.BUDGET_UM = param.BUDGET_UM;
                        if (!string.IsNullOrEmpty(param.PROJECT_CODE)) model.Query.PROJECT_CODE = param.PROJECT_CODE;
                        // 事業計画メンテナンス遷移の場合、再検索する
                        if (model.Query.REDIRECT_SCREEN_ID == SystemConst.SCREEN_ID.L0102)
                        {
                            L0101Transaction st = new L0101Transaction(this.Dao);
                            //セッション情報をモデルに設定
                            SetQueryModelFromSession(model);
                            st.Search(model);
                        }
                        return View("Index", model);
                    }
                }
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
        public ActionResult Clear(L0101Model model, L0101Model.L0101Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0101Transaction st = new L0101Transaction(this.Dao);
                model.Query = new L0101Model.L0101Query();
                //条件部の初期値設定
                //セッション．周期を取得
                model.Query.BP_CYCLE = Session.GetCycle();
                //周期をもとに期間の開始・終了の初期値を設定する。
                string ym = Session.GetBatch().CurrentYearMonth;
                string[] curPeriod = st.GetCurrentPeriod(model.Query.BP_CYCLE, ym);
                model.Query.PERIOD_FROM = curPeriod[0];
                model.Query.PERIOD_TO = curPeriod[1];
                //完了フラグの初期値を設定する。
                model.Query.COMP_FLAG = SystemConst.COMP_FLG.O;
                //表示金額の初期値を設定する。
                model.Query.DISPLAY_AMT = SystemConst.DISPLAY_AMT.PLAN_AMT;
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                //検索結果を初期化する。
                model.Result = new L0101Model.L0101Result();
                ActionResult result = View("Index", model);
                if (param != null)
                {
                    //画面遷移パラメータありの場合、検索条件を設定して検索を実行する。
                    bool isExistsParam = false;
                    if (!string.IsNullOrEmpty(param.BUDGET_UM))
                    {
                        model.Query.BUDGET_UM = param.BUDGET_UM;
                        isExistsParam = true;
                    }
                    if (!string.IsNullOrEmpty(param.PROJECT_CODE))
                    {
                        model.Query.PROJECT_CODE = param.PROJECT_CODE;
                        isExistsParam = true;
                    }
                    if (!string.IsNullOrEmpty(param.BUSINESS_PLAN_NO))
                        model.Query.BUSINESS_PLAN_NO = param.BUSINESS_PLAN_NO;
                    if (isExistsParam)
                        result = Search(model);
                }
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0101_RESULT] = model.Result;
                return result;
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
        /// 画面遷移
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Redirect(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0102:
                        //事業計画メンテナンス
                        L0102Model.L0102Query l0102query = new L0102Model.L0102Query();
                        l0102query.BUSINESS_PLAN_NO = model.Query.REDIRECT_PARAM;
                        l0102query.COMPARE_PLAN_YM = (string.IsNullOrEmpty(model.Query.COMP_PERIOD) ? string.Empty : model.Query.COMP_PERIOD.Replace("/", ""));
                        l0102query.ARRANGE_FLAG = model.Query.ARRANGE_FLAG;
                        l0102query.FIRST_PLAN_YM = model.Query.PERIOD_FROM_DISPLAY;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0102query);
                        break;
                    case SystemConst.SCREEN_ID.L0103:
                        //事業計画集計一覧
                        L0103Model.L0103Query l0103query = new L0103Model.L0103Query();
                        l0103query.BUDGET_UM = model.Query.REDIRECT_PARAM;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0103query);
                        break;
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        L0902Model.L0902Query l0902query = new L0902Model.L0902Query();
                        l0902query.BUDGET_UM = model.Query.BUDGET_UM;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902query);
                        break;
                    case SystemConst.SCREEN_ID.L0903:
                        //プロジェクトコード検索
                        L0903Model.L0903Query l0903query = new L0903Model.L0903Query();
                        l0903query.PROJECT_CODE = model.Query.PROJECT_CODE;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0903query);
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0101Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0101Transaction st = new L0101Transaction(this.Dao);
                //セッション情報をモデルに設定
                SetQueryModelFromSession(model);
                if (!isValidation || this.SearchValidation(model, st)) st.Search(model);
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0101_RESULT] = model.Result;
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
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model"></param>
        /// <param name="tran"></param>
        /// <returns></returns>
        public bool SearchValidation(L0101Model model, L0101Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0101Model.L0101Result();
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
        /// 件数チェック
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult SearchCheck(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0101Transaction st = new L0101Transaction(this.Dao);
                model.Query.BP_CYCLE = Session.GetCycle();
                st.Search(model);
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = maxCnt });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        /// <summary>
        /// 予算単位に該当する事業計画番号一覧を返す。
        /// 予算単位未入力時は空を返す。
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <returns>事業計画番号一覧</returns>
        public ActionResult GetBusinessPlanNoList(string budget)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            // セッション．バッチ情報を取得
            BatchModel batModel = new BatchModel();
            if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
            // セッション．参照権限を取得
            bool refAuth = false;
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                refAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            // セッション．参照可能予算単位を取得
            string[] refBudgetList = null;
            if (!refAuth && Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                refBudgetList = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
            L0101Transaction st = new L0101Transaction(this.Dao);
            string budgetName = st.GetBudgetName(batModel.CurrentYear, budget);
            CodeMasterModel model = st.GetBusinessPlanNo(budget, refBudgetList);
            return Json(new { list = model.ToNameBoxList(), name = budgetName });
        }

        /// <summary>
        /// 計画名称取得
        /// </summary>
        /// <param name="businessPlanNo">事業計画番号</param>
        /// <returns></returns>
        public ActionResult GetPlanName(string businessPlanNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0101Transaction st = new L0101Transaction(this.Dao);
            CodeMasterModel model = st.GetPlanName(businessPlanNo);
            return Json(model.ToNameList());
        }

        /// <summary>
        /// 経理全件承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KApproveAll(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.DEP_APPROVED, SystemConst.STATUS.ACC_APPROVED, budgetList, true);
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
        /// 経理承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KApprove(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.DEP_APPROVED, SystemConst.STATUS.ACC_APPROVED, budgetList, false);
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
        /// 経理解除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult KKaijo(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.ACC_APPROVED, SystemConst.STATUS.MODYFING, budgetList, false);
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
        /// 部門　承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Approve(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.REQUEST, SystemConst.STATUS.DEP_APPROVED, budgetList, false);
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
        /// 部門　全件承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult ApproveAll(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.REQUEST, SystemConst.STATUS.DEP_APPROVED, budgetList, true);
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
        /// 解除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Kaijo(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetAutBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.DEP_APPROVED, SystemConst.STATUS.MODYFING, budgetList, false);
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
        /// 申請
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Apply(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetUpdBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.MODYFING, SystemConst.STATUS.REQUEST, budgetList, false);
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
        /// 申請取消
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult ApplyCancel(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string[] budgetList = Session.GetUpdBudget();
                UpdateStatusImpl(model, SystemConst.STATUS.REQUEST, SystemConst.STATUS.MODYFING, budgetList, false);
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
        /// ステータス更新
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="curStatus">現在ステータス</param>
        /// <param name="newStatus">新ステータス</param>
        /// <param name="budgetList">予算単位リスト</param>
        /// <param name="isAll">全件承認</param>
        public void UpdateStatusImpl(L0101Model model, string curStatus, string newStatus, string[] budgetList, bool isAll)
        {
            // トランザクション
            L0101Transaction st = new L0101Transaction(this.Dao);
            //前回の検索条件に戻す。
            var query = Session.GetHistory().Recovery(model.ScreenId);
            model.Query = (L0101Model.L0101Query)query;
            //セッション情報を取得する。
            //管理者権限
            bool isAdmin = Session.GetAdminAuth();
            int done = st.UpdateStatus(model, Session.GetUser().UserUid, curStatus, newStatus, isAll, isAdmin, budgetList);
            MessageModel msg = null;
            if (done > 0)
                //正常終了
                msg = st.GetMessage(SystemConst.MESSAGE_ID.I0002);
            else if (done == 0)
                //対象データなし
                msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
            else
                //排他エラー
                msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
            ViewData.SetOnLoadMessage(msg);
            //バックアップしないで検索
            st.Search(model);
        }

        /// <summary>
        /// ファイルアップロード
        /// </summary>
        /// <returns></returns>
        [HttpPost]
        public ActionResult UploadFile(string businessPlanNo)
        {
            string fileName = string.Empty;
            for (int i = 0; i < Request.Files.Count; i++)
            {
                var file = Request.Files[i];
                fileName = Path.GetFileName(file.FileName);
                System.IO.Stream fileContent = file.InputStream;
                long contentSize = fileContent.Length;
                //サイズ制限するならここでチェック
                if (contentSize > SystemConst.UPLOAD_FILE.MAX_FILE_FIZE)
                    return Json(new { result = "error", error = "ファイルサイズが大きすぎます。<br>１メガバイト以下のファイルを指定してください。" });
                //ファイルの内容を読み取ってバイナリ配列に格納する。
                byte[] content = new byte[contentSize];
                fileContent.Read(content, 0, (int)contentSize);
                //ファイルを保存する場合はこちら
                string saveFilePath = Path.Combine(Server.MapPath(SystemConst.UPLOAD_FILE.DEFAULT_SAVE_FOLDER), fileName);
                file.SaveAs(saveFilePath);
            }
            return Json(new { result = "success", filename = fileName });
        }

        /// <summary>
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0101Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0101Transaction st = new L0101Transaction(this.Dao);
                //セッション情報をモデルに設定
                SetQueryModelFromSession(model);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0101);
                //全件取得（ページングしない）
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0101_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0101Model.L0101Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0101Model.L0101Result)Session[SystemConst.SESSION_KEY.L0101_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0101).Title;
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
                L0101Model model = new L0101Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0101Model;
                }
                //全て選択を表示する。
                model.Query.VisibleSelectAll = true;
                //セッション情報を取得
                bool adminAuth = Session.GetAdminAuth();
                bool autAuth = Session.GetAutAuth();
                bool refAuth = Session.GetRefAuth();
                string[] budgetList = Session.GetRefBudget();
                string[] updBudgetList = Session.GetUpdBudget();
                string[] autBudgetList = Session.GetAutBudget();
                // トランザクション
                L0101Transaction st = new L0101Transaction(this.Dao);
                //予算種別
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUDGET_TYPE));
                //事業計画番号
                ViewData.AddCodeMaster(st.GetBusinessPlanNo(model.Query.BUDGET_UM, budgetList));
                //プロジェクトコード
                ViewData.AddCodeMaster(st.GetProjectName());
                //プロジェクト種別マスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.BUSINESS_PLAN_TYPE));
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.STATUS));
                //完了フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.COMP_FLAG));
                //期間延長有無
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTEND_FLAG));
                //臨時作成フラグ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.EXTRA_FLAG));
                //投資目的大分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_L));
                //投資目的小分類
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.INVEST_PURPOSE_S));
                //表示金額
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.DISPLAY_AMT));
                //比較対象事業計画(期間)
                ViewData.AddCodeMaster(st.GetPlanYM());
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    bool disableUpd = (!adminAuth & updBudgetList.Length == 0);
                    topMenu.AddBumonButton("Add", SystemConst.HEADER_BUTTON.ADD, disableUpd);
                    topMenu.AddBumonButton("Apply", SystemConst.HEADER_BUTTON.APPLY, disableUpd);
                    topMenu.AddBumonButton("ApplyCancel", SystemConst.HEADER_BUTTON.APPLY_CANCEL, disableUpd);
                    bool disableAut = ((!adminAuth & !autAuth) | (!adminAuth & autBudgetList.Length == 0));
                    topMenu.AddBumonButton("ApproveAll", SystemConst.HEADER_BUTTON.BUMON_ALL_APPROVE, disableAut);
                    topMenu.AddBumonButton("Approve", SystemConst.HEADER_BUTTON.BUMON_APPROVE, disableAut);
                    topMenu.AddBumonButton("Kaijo", SystemConst.HEADER_BUTTON.BUMON_RELEASE, disableAut);
                    topMenu.AddKeiriButton("KApproveAll", SystemConst.HEADER_BUTTON.KEIRI_ALL_APPROVE, !adminAuth);
                    topMenu.AddKeiriButton("KApprove", SystemConst.HEADER_BUTTON.KEIRI_APPROVE, !adminAuth);
                    topMenu.AddKeiriButton("KKaijo", SystemConst.HEADER_BUTTON.KEIRI_RELEASE, !adminAuth);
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
        /// セッションから必要な項目を条件部に設定する。
        /// </summary>
        /// <param name="model"></param>
        private void SetQueryModelFromSession(L0101Model model)
        {
            //セッション情報をモデルに設定
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = (bool)Session[SystemConst.SESSION_KEY.REF_AUTH];
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                model.Query.RefBudget = (string[])Session[SystemConst.SESSION_KEY.REF_BUDGET];
            model.Query.BP_CYCLE = Session.GetCycle();
            BatchModel batmdl = Session.GetBatch();
            if (batmdl != null)
                model.Query.CurrentYM = batmdl.CurrentYearMonth;
        }

        #endregion

    }
}