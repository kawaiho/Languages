using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Diagnostics;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// テスト画面用コントローラー
    /// </summary>
    public class T0001Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(T0001Model model)
        {
            LogUtil.MethodStart();
            try
            {
                string msg = string.Empty;
                // 最初のロード時はnull。それ以外は有り
                var query = Session.GetHistory().Recovery(model.ScreenId);
                if (query == null)
                {
                    // 最初のロード時
                    Clear(model);
                    return View("Index", model);
                }
                else
                {
                    // 画面遷移先から戻った時
                    // クエリを戻す
                    model.Query = (T0001Model.T0001Query)query;
                    switch (model.Query.REDIRECT_SCREEN_ID)
                    {
                        case SystemConst.SCREEN_ID.L0904:
                            // 稟議決裁検索
                            model.Query.APPROVAL_NO = Request.Params["APPROVAL_NO"] ?? model.Query.APPROVAL_NO;
                            model.Query.APPROVAL_BNO = Request.Params["APPROVAL_BNO"] ?? model.Query.APPROVAL_BNO;
                            break;
                        case SystemConst.SCREEN_ID.L0902:
                            // 予算単位検索
                            if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                                model.Query.REDIRECT_COL1 = Request.Params["BUDGET_UM"] ?? model.Query.PLAN_BUMON_CODE;
                            else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                                model.Query.REDIRECT_COL2 = Request.Params["BUDGET_UM"] ?? model.Query.BUMON_CODE;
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
        /// ビュー処理前
        /// </summary>
        /// <param name="filterContext"></param>
        protected override void OnActionExecuted(ActionExecutedContext filterContext)
        {
            LogUtil.MethodStart();
            try
            {
                if (Request.IsAjaxRequest()) return;
                T0001Model model = new T0001Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null)
                        model = result.Model as T0001Model;
                }
                // トランザクション
                T0001Transaction st = new T0001Transaction(this.Dao);
                ViewData.AddCodeMaster(st.GetLargeClassList());
                if (string.IsNullOrEmpty(model.Query.LARGE_CLASS_CODE))
                    ViewData.AddCodeMaster(st.GetMiddleClassList(""));
                else
                    ViewData.AddCodeMaster(st.GetMiddleClassList(model.Query.LARGE_CLASS_CODE));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                    topMenu.AddBumonButton("Register", SystemConst.HEADER_BUTTON.REGIST);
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
        public ActionResult Clear(T0001Model model, T0001Model.T0001Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                T0001Transaction st = new T0001Transaction(this.Dao);
                model.Query = new T0001Model.T0001Query();
                //検索条件を履歴に退避する。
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
        /// 
        /// </summary>
        /// <param name="budget"></param>
        /// <returns></returns>
        public ActionResult GetMiddleClassCode(string largeClassCode)
        {
            T0001Transaction st = new T0001Transaction(this.Dao);
            T0001Model.T0001Query query = new T0001Model.T0001Query();
            CodeMasterModel model = st.GetMiddleClassList(largeClassCode);
            return Json(new { list = model.ToNameBoxList() });
        }

        /// <summary>
        /// 
        /// </summary>
        /// <param name="budget"></param>
        /// <returns></returns>
        public ActionResult GetMiddleClassName(string largeClassCode, string divDtlNo)
        {
            T0001Transaction st = new T0001Transaction(this.Dao);
            T0001Model.T0001Query query = new T0001Model.T0001Query();
            string mName = st.GetMiddleClassName(largeClassCode, divDtlNo);
            return Json(new { name = mName });
        }

        /// <summary>
        /// 区分明細マスタの区分明細名を取得する
        /// </summary>
        /// <param name="divNo"></param>
        /// <param name="divDtlNo"></param>
        /// <returns></returns>
        public ActionResult GetDivDtlNoName(string divNo, string divDtlNo)
        {
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            L0406Transaction st = new L0406Transaction(this.Dao);
            var divDtlNoName = st.GetDivDtlNoName(divNo, divDtlNo);
            return Json(new { name = divDtlNoName });
        }

        /// <summary>
        /// 共通メソッドテスト
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult CommonMethodTest(T0001Model model)
        {
            BaseTransaction bt = new BaseTransaction(this.Dao);
            MessageModel mm = bt.GetMessage(SystemConst.MESSAGE_ID.W1101, "abc");
            Debug.WriteLine(mm.TEXT);
            Debug.WriteLine(mm.LEVEL);
            // 名称取得
            Debug.WriteLine(bt.GetProjectName("10001"));
            Debug.WriteLine(bt.GetSubjectName("F151001", "001"));
            Debug.WriteLine(bt.GetContractBudgetName("12P10"));
            Debug.WriteLine(bt.GetUserName("3594469"));
            Debug.WriteLine(bt.GetDepName("02G0003"));
            Debug.WriteLine(bt.GetBudgetName("2015", "02G00"));
            int intYM = 201501;
            for (int i = 1; i < 13; i++)
            {
                Debug.WriteLine(intYM + " Q:" + DateUtil.GetPlanEnd(intYM.ToString(), "Q"));
                Debug.WriteLine(intYM + " M:" + DateUtil.GetPlanEnd(intYM.ToString(), "M"));
                Debug.WriteLine(intYM + " H:" + DateUtil.GetPlanEnd(intYM.ToString(), "H"));
                intYM += 1;
            }
            return View("Index", model);
        }

        /// <summary>
        /// ログ出力テスト
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult LogTest(T0001Model model)
        {
            LogUtil.MethodStart();
            LogUtil.MethodExit();
            // システムログ
            Exception ex = new Exception("例外テスト");
            LogUtil.Fatal(ex);
            LogUtil.Debug("デバッグメッセージ出力");
            LogUtil.Info("情報メッセージ出力");
            // 監査ログ
            LogUtil.WriteAudit(SystemConst.SCREEN_ID.T0001, "WriteAuditのテスト", "127.0.0.1");
            return View("Index", model);
        }

        /// <summary>
        /// 画面遷移テスト
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult RedirectTest(T0001Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                // 固定資産検索ダイアログ
                L0905Model.L0905Query l0905query = new L0905Model.L0905Query();
                l0905query.ASSETS_NO = string.Empty;
                l0905query.REVISION = string.Empty;
                l0905query.STATUS = SystemConst.STATUS.MODYFING;
                redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0905query);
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
        /// セッション情報確認
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult SessionTest(T0001Model model)
        {
            // セッション情報確認
            UserModel um = Session.GetUser();
            Debug.WriteLine("UserCode:" + um.UserCode);
            Debug.WriteLine("UserUid:" + um.UserUid);
            Debug.WriteLine("GetUserName:" + Session.GetUserName());
            Debug.WriteLine("GetOrgName:" + Session.GetOrgName());
            Debug.WriteLine("GetUserRole:" + Session.GetUserRole());
            Debug.WriteLine("GetMenu:" + Session.GetMenu());
            Debug.WriteLine("GetMenuTitle:" + Session.GetMenuTitle("L0406"));
            Debug.WriteLine("GetBatch:" + Session.GetBatch());
            Debug.WriteLine("GetMessageMap:" + Session.GetMessageMap());
            Debug.WriteLine("GetHistory:" + Session.GetHistory());
            Debug.WriteLine("GetCycle:" + Session.GetCycle());
            Debug.WriteLine("GetCycleName:" + Session.GetCycleName());
            Debug.WriteLine("GetAdminAuth:" + Session.GetAdminAuth());
            Debug.WriteLine("GetAutAuth:" + Session.GetAutAuth());
            Debug.WriteLine("GetRefAuth:" + Session.GetRefAuth());
            Debug.WriteLine("CurrentYear:" + Session.GetBatch().CurrentYear);
            Debug.WriteLine("CurrentYearMonth:" + Session.GetBatch().CurrentYearMonth);
            Debug.WriteLine("ReportingResultDate:" + Session.GetBatch().ReportingResultDate);
            string[] refBud = Session.GetRefBudget();
            string[] updBud = Session.GetUpdBudget();
            string[] autBud = Session.GetAutBudget();
            string[] issBud = Session.GetIssueBudget();
            int cnt = 0;
            foreach (string val in refBud)
                Debug.WriteLine("参照可能予算単位　refBud:" + cnt + ":" + val);
            cnt = 0;
            foreach (string val in updBud)
                Debug.WriteLine("更新可能予算単位　updBud:" + cnt + ":" + val);
            cnt = 0;
            foreach (string val in autBud)
                Debug.WriteLine("承認可能予算単位　autBud:" + cnt + ":" + val);
            cnt = 0;
            foreach (string val in issBud)
                Debug.WriteLine("承認可能発注予算単位　issBud:" + cnt + ":" + val);
            return View("Index", model);
        }

        #endregion

    }
}