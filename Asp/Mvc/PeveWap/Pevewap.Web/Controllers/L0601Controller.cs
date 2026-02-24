using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System;
using System.Data;
using System.Text.RegularExpressions;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// 投資予算繰越画面コントローラ
    /// </summary>
    public class L0601Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0601Model model, L0601Model.L0601Query param)
        {
            LogUtil.MethodStart();
            try
            {
                //初回表示
                Clear(model);
                return Search(model);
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
        public ActionResult Clear(L0601Model model)
        {
            LogUtil.MethodStart();
            try
            {
                L0601Transaction st = new L0601Transaction(this.Dao);
                model.Query = new L0601Model.L0601Query();
                //条件部の初期値設定
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                //検索結果を初期化する。
                model.Result = new L0601Model.L0601Result();
                ActionResult result = View("Index", model);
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
        /// 検索
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Search(L0601Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0601Transaction st = new L0601Transaction(this.Dao);
                st.Search(model);
                //表示項目設定
                SetDisplayParm(model, st);
                //バックアップ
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
        /// 画面項目内容設定
        /// </summary>
        /// <param name="model"></param>
        private void SetDisplayParm(L0601Model model, L0601Transaction st)
        {
            DataTable dtResult = model.Result.Table;
            string sCurrentDay = "";
            DateTime dCurrentYearMonth = new DateTime();
            DateTime dCycleStart = new DateTime();
            DateTime dCycleEnd = new DateTime();
            DateTime dNextCycleStart = new DateTime();
            int iBatchPracticalDays = 0;
            //セッション情報から表示内容をモデルに設定
            if (Session.GetBatch().CurrentYear != null)
                //年度
                model.Query.C_LIST_YEAR = Session.GetBatch().CurrentYear + "年度";
            if (Session.GetBatch().CurrentYearMonth != null)
            {
                //今年度開始日付取得（yyyyMMdd→yyyy/MM/ddから日付型へ変換）
                sCurrentDay = Regex.Replace(Session.GetBatch().CurrentYearMonth + "01", @"(\d{4})(\d{2})(\d{2})", @"$1/$2/$3");
                DateTime.TryParse(sCurrentDay, out dCurrentYearMonth);
            }
            if (Session[SystemConst.SESSION_KEY.CYCLE] != null)
            {
                //今期期間
                dCycleStart = dCurrentYearMonth;
                dCycleEnd = st.GetFixDateCycle(dCycleStart, dtResult.Rows[0]["CYCLE"].ToString());
                model.Query.C_LIST_P_TERM = string.Format("{0}月 - {1}月", dCycleStart.Month.ToString(), dCycleEnd.Month.ToString());
                //次期期間
                dCycleStart = dCycleEnd.AddMonths(1);
                dCycleEnd = st.GetFixDateCycle(dCycleStart, (string)Session[SystemConst.SESSION_KEY.CYCLE]);
                model.Query.C_LIST_N_TERM = string.Format("{0}月 - {1}月", dCycleStart.Month.ToString(), dCycleEnd.Month.ToString());
                //次期開始日退避
                dNextCycleStart = dCycleStart;
                if (dNextCycleStart.Month == 4)
                    //年度繰越あり
                    model.Query.YEAR_OVER = "1";
            }
            if (Session[SystemConst.SESSION_KEY.CYCLE_NAME] != null)
                //周期
                model.Query.C_LIST_CYCLE = (string)Session[SystemConst.SESSION_KEY.CYCLE_NAME];
            //検索データが無い場合は処理終了
            if (model.Query.TotalCount == 0 || dtResult.Rows.Count == 0) return;
            //検索データから表示内容をモデルに設定
            //実行可否
            switch (dtResult.Rows[0]["RUNNING_FLAG"].ToString())
            {
                case SystemConst.RUNNING_FLAG.RUN:
                    model.Query.C_LIST_EXECTABLY = "実行中";
                    break;
                case SystemConst.RUNNING_FLAG.NOT:
                    //バッチ実行可能日数
                    if (Session[SystemConst.SESSION_KEY.BAT_PRACTICAL_DAYS] != null)
                        int.TryParse((string)Session[SystemConst.SESSION_KEY.BAT_PRACTICAL_DAYS], out iBatchPracticalDays);
                    if (st.CheckBatchPossible(dNextCycleStart, iBatchPracticalDays))
                    {
                        model.Query.C_LIST_EXECTABLY = "実行可";
                        //実行可の場合、処理ボタンを有効化
                        model.Query.EXECUTE_INVALID = false;
                    }
                    else
                        model.Query.C_LIST_EXECTABLY = "実行不可";
                    break;
            }
            //処理内容
            dCycleEnd = dCurrentYearMonth.AddMonths(-1);
            if (dCurrentYearMonth.Month != 4)
            {
                dCycleStart = st.GetFixDateCycle(dCycleEnd, dtResult.Rows[0]["CYCLE"].ToString(), false);
                model.Query.L_LIST_PERIOD = string.Format("{0}月 - {1}月", dCycleStart.Month.ToString(), dCycleEnd.Month.ToString());
            }
            else
                // 年度繰越後の場合、年度繰越前の周期が分からない
                model.Query.L_LIST_PERIOD = string.Format("{0}月 - {1}月", "?", dCycleEnd.Month.ToString());
            model.Query.L_LIST_PERIOD = model.Query.L_LIST_PERIOD + " ⇒ " + model.Query.C_LIST_P_TERM;
            //実行日時
            model.Query.L_LIST_TIME = dtResult.Rows[0]["EFFEND_DATE"].ToString();
            //ステータス
            model.Query.L_LIST_STATUS = dtResult.Rows[0]["RESULT_NAME"].ToString();
            //メッセージ
            model.Query.L_LIST_MESSAGE = dtResult.Rows[0]["MESSAGE"].ToString();
            return;
        }

        /// <summary>
        /// 繰越バッチ実行
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Execute(L0601Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0601Transaction st = new L0601Transaction(this.Dao);
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                model.Query = (L0601Model.L0601Query)query;
                MessageModel msg = null;
                //ログディレクトリ
                string sLogOutputPath = st.GetLogDirectoryPath();
                //処理結果
                string done = st.RunCarriedForwardBatch(model, Session.GetUser().UserUid, sLogOutputPath);
                if (done == "0")
                    //正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0002);
                else if (done == "1")
                    //警告終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W9220);
                else
                    //異常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.E0001);
                ViewData.SetOnLoadMessage(msg);
                //画面再表示
                Clear(model);
                return Search(model);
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
                L0601Model model = new L0601Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0601Model;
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
                L0601Transaction st = new L0601Transaction(this.Dao);
                base.OnActionExecuted(filterContext);
            }
            catch (Exception ex)
            {
                LogUtil.Fatal(ex);
                RedirectSystemError();
            }
            finally
            {
                LogUtil.MethodExit();
            }
        }

        #endregion

    }
}