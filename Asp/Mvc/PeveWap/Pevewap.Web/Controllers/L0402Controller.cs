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
    /// 固定資産一覧コントローラ
    /// </summary>
    public class L0402Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0402Model model, L0402Model.L0402Query param)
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
                    model.Query = (L0402Model.L0402Query)query;
                    if (Session[SystemConst.SESSION_KEY.L0402_RESULT] != null)
                        //前回の検索結果を復元する。
                        model.Result = (L0402Model.L0402Result)Session[SystemConst.SESSION_KEY.L0402_RESULT];
                    if (string.IsNullOrEmpty(model.Query.REDIRECT_SCREEN_ID))
                        //検索画面からの結果なしの場合、モデルをそのまま返す。
                        return View("Index", model);
                    else
                    {
                        //検索画面からの結果ありの場合
                        //画面遷移パラメータを検索条件に設定する。
                        switch (model.Query.REDIRECT_SCREEN_ID)
                        {
                            case SystemConst.SCREEN_ID.L0406:
                                // 固定資産メンテナンス
                                //一覧再検索
                                setBasicCondition(model);
                                return this.Search(model, false);
                            case SystemConst.SCREEN_ID.L0902:
                                // 予算単位検索
                                if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                                    model.Query.PLAN_BUMON_CODE = param.BUDGET_UM ?? model.Query.PLAN_BUMON_CODE;
                                else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                                    model.Query.BUMON_CODE = param.BUDGET_UM ?? model.Query.BUMON_CODE;
                                break;
                            case SystemConst.SCREEN_ID.L0904:
                                // 稟議決裁検索
                                if (model.Query.REDIRECT_SRC == "APPROVAL_NO")
                                {
                                    model.Query.APPROVAL_NO = param.APPROVAL_NO ?? model.Query.APPROVAL_NO;
                                    model.Query.APPROVAL_BNO = param.APPROVAL_BNO ?? model.Query.APPROVAL_BNO;
                                }
                                else if (model.Query.REDIRECT_SRC == "RE_APPROVAL_NO")
                                {
                                    model.Query.RE_APPROVAL_NO = param.APPROVAL_NO ?? model.Query.RE_APPROVAL_NO;
                                    model.Query.RE_APPROVAL_BNO = param.APPROVAL_BNO ?? model.Query.RE_APPROVAL_BNO;
                                }
                                break;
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
        public ActionResult Clear(L0402Model model, L0402Model.L0402Query param = null)
        {
            LogUtil.MethodStart();
            try
            {
                L0402Transaction st = new L0402Transaction(this.Dao);
                model.Query = new L0402Model.L0402Query();
                //条件部の初期値設定
                model.Query.ASSETS_SRC = SystemConst.ASSETS_SRC.PEVEWAP;
                //タイムスタンプの初期値を設定する。
                model.Query.TimeStamp = st.GetSysdate();
                //検索結果を初期化する。
                model.Result = new L0402Model.L0402Result();
                ActionResult result = View("Index", model);
                //検索条件を履歴に退避する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                //検索結果をセッションに保持する。
                Session[SystemConst.SESSION_KEY.L0402_RESULT] = model.Result;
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
        public ActionResult Redirect(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //現在のモデルを保持する。
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                RedirectToRouteResult redirect = null;
                switch (model.Query.REDIRECT_SCREEN_ID)
                {
                    case SystemConst.SCREEN_ID.L0403:
                        // 固定資産金額内訳
                        L0403Model.L0403Query l0403Q = new L0403Model.L0403Query();
                        l0403Q.ASSETS_NO = model.Query.SetAssetsNo;
                        l0403Q.REVISION = model.Query.SetRevision;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0403Q);
                        break;
                    case SystemConst.SCREEN_ID.L0406:
                        //固定資産メンテナンス
                        L0406Model.L0406Query l0406query = new L0406Model.L0406Query();
                        l0406query.ASSETS_NO = model.Query.SetAssetsNo;
                        l0406query.REVISION = model.Query.SetRevision;
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0406query);
                        break;
                    case SystemConst.SCREEN_ID.L0902:
                        //予算単位検索
                        L0902Model.L0902Query l0902Q = new L0902Model.L0902Query();
                        if (model.Query.REDIRECT_SRC == "PLAN_BUMON_CODE")
                        {
                            l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.NO_LIMIT;
                            l0902Q.BUDGET_UM = model.Query.PLAN_BUMON_CODE;
                        }
                        else if (model.Query.REDIRECT_SRC == "BUMON_CODE")
                        {
                            l0902Q.SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
                            l0902Q.BUDGET_UM = model.Query.BUMON_CODE;
                        }
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0902Q);
                        break;
                    case SystemConst.SCREEN_ID.L0904:
                        // 稟議決裁検索
                        L0904Model.L0904Query l0904Q = new L0904Model.L0904Query();
                        if (model.Query.REDIRECT_SRC == "APPROVAL_NO")
                        {
                            l0904Q.APPROVAL_NO = model.Query.APPROVAL_NO;
                            l0904Q.APPROVAL_BNO = model.Query.APPROVAL_BNO;
                        }
                        else if (model.Query.REDIRECT_SRC == "RE_APPROVAL_NO")
                        {
                            l0904Q.APPROVAL_NO = model.Query.RE_APPROVAL_NO;
                            l0904Q.APPROVAL_BNO = model.Query.RE_APPROVAL_BNO;
                        }
                        redirect = RedirectToAction("Load", model.Query.REDIRECT_SCREEN_ID, l0904Q);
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
        public ActionResult Search(L0402Model model, bool isValidation = true)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                if (!isValidation || this.SearchValidation(model, st))
                {
                    setBasicCondition(model);
                    st.Search(model);
                }
                //バックアップ
                Session.GetHistory().BackUp(model.ScreenId, model.Query);
                Session[SystemConst.SESSION_KEY.L0402_RESULT] = model.Result;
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
        /// 検索共通の基本条件（権限など）をセットします
        /// </summary>
        /// <param name="model"></param>
        private void setBasicCondition(L0402Model model)
        {
            // 管理者権限
            if (Session[SystemConst.SESSION_KEY.IS_ADM] != null)
                model.Query.IsAdmin = Session.GetAdminAuth();
            // 参照権限
            if (Session[SystemConst.SESSION_KEY.REF_AUTH] != null)
                model.Query.RefAuth = Session.GetRefAuth();
            // 参照予算単位
            if (Session[SystemConst.SESSION_KEY.REF_BUDGET] != null)
                model.Query.RefBudget = Session.GetRefBudget();
        }

        /// <summary>
        /// 検索時の入力チェック
        /// </summary>
        /// <param name="model"></param>
        /// <param name="tran"></param>
        /// <returns></returns>
        public bool SearchValidation(L0402Model model, L0402Transaction tran)
        {
            LogUtil.MethodStart();
            try
            {
                //入力チェック
                DateTime workDtm;
                //開始日チェック
                if (!string.IsNullOrEmpty(model.Query.REPAY_FROM) && !DateTime.TryParseExact(model.Query.REPAY_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.REPAY_FROM", SystemConst.MESSAGE_ID.W1129, "償却開始日 開始");
                //終了日チェック
                if (!string.IsNullOrEmpty(model.Query.REPAY_TO) && !DateTime.TryParseExact(model.Query.REPAY_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm))
                    SetError("Query.REPAY_TO", SystemConst.MESSAGE_ID.W1129, "償却開始日 終了");
                //日付対象関係チェック
                if (!string.IsNullOrEmpty(model.Query.REPAY_FROM) && !DateTime.TryParseExact(model.Query.REPAY_FROM, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && !string.IsNullOrEmpty(model.Query.REPAY_TO) && !DateTime.TryParseExact(model.Query.REPAY_TO, SystemConst.MS_FORMAT.DATE, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out workDtm)
                        && model.Query.REPAY_TO.CompareTo(model.Query.REPAY_FROM) < 0)
                    SetError("Query.REPAY_TO", SystemConst.MESSAGE_ID.W9060);
                if (errorModels.MsgInfo.Count > 0)
                {
                    errorModels.MsgKbn = MsgType.E.ToString();
                    SaveError();
                    model.Result = new L0402Model.L0402Result();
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
        public ActionResult SearchCheck(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                this.errorModels = new ErrorModels();
                if (this.SearchValidation(model, st))
                {
                    setBasicCondition(model);
                    st.Search(model);
                }
                int maxCnt = Int32.Parse(ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.SEARCH_LIMIT_COUNT]);
                if (model.Query.TotalCount > maxCnt)
                    return Json(new { result = "over", count = maxCnt });
                else
                    return Json(new { result = "success", count = model.Query.TotalCount });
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
        /// 予算単位名を返します
        /// </summary>
        /// <param name="budget">予算単位</param>
        /// <param name="selKb">絞り込み区分</param>
        /// <returns>予算単位名</returns>
        public ActionResult GetBudgetName(string budget, string selKb)
        {
            string bName = string.Empty;
            L0402Transaction st = new L0402Transaction(this.Dao);
            if (!Request.IsAjaxRequest()) return new EmptyResult();
            switch (selKb)
            {
                case SystemConst.BUDGET_SELECT_KB.NO_LIMIT:
                    // セッション．バッチ情報を取得
                    BatchModel batModel = new BatchModel();
                    if (Session[SystemConst.SESSION_KEY.BATCH_INFO] != null)
                        batModel = (BatchModel)Session[SystemConst.SESSION_KEY.BATCH_INFO];
                    bName = st.GetBudgetName(batModel.CurrentYear, budget);
                    break;
                case SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT:
                    bName = st.GetContractBudgetName(budget);
                    break;
            }
            return Json(new { name = bName });
        }

        /// <summary>
        /// 案件名称を返します
        /// </summary>
        /// <param name="approval_no">稟議決裁番号</param>
        /// <param name="approval_bno">稟議枝番</param>
        /// <returns>案件名称</returns>
        public ActionResult GetSubjectName(string approvalNo, string approvalBNo)
        {
            L0402Transaction st = new L0402Transaction(this.Dao);
            string subjectName = st.GetSubjectName(approvalNo, approvalBNo);
            return Json(new { name = subjectName });
        }

        /// <summary>
        /// 改造登録
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Revise(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                //セッション情報を取得する。
                //管理者権限
                bool isAdmin = Session.GetAdminAuth();
                //更新予算単位
                string[] budgetList = Session.GetUpdBudget();
                MessageModel msg = null;
                int done = st.InsertNewRev(model, Session.GetUser().UserUid, isAdmin, budgetList);
                if (done > 0)
                    //正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0061, done.ToString());
                else if (done == 0)
                    //対象データなし
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
                else if (done == -2)
                    //版数超過
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W1137, model.Query.SetAssetsNo);
                else
                    //排他エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                ViewData.SetOnLoadMessage(msg);
                //バックアップしないで検索
                setBasicCondition(model);
                st.Search(model);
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
        /// 償却申請
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Apply(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //更新予算単位
                string[] budgetList = Session.GetUpdBudget();
                //必須登録カラム
                string[] requiredList = {
                                            "ASSETS_NAME"
                                            , "ASSETS_SHORT_NAME"
                                            , "PLAN_BUMON_CODE"
                                            , "BUMON_CODE" 
                                            , "OFFICE_CODE"
                                            , "REPAY_EXPECTED_DATE"
                                            , "REPAY_DATE"
                                            , "LARGE_CLASS_CODE"
                                            , "MIDDLE_CLASS_CODE"
                                            , "SMALL_CLASS_CODE"
                                            , "ASSETS_USE_DTL_CODE"
                                            , "MAIN_VENDOR_CODE"
                                        };
                UpdateStatusImpl(model, new string[] { SystemConst.ASSETS_STATUS.MODYFING }, SystemConst.ASSETS_STATUS.REQUEST, budgetList, requiredList);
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
        public ActionResult ApplyCancel(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //更新予算単位
                string[] budgetList = Session.GetUpdBudget();
                string[] requiredList = new string[0];
                UpdateStatusImpl(model, new string[] { SystemConst.ASSETS_STATUS.REQUEST }, SystemConst.ASSETS_STATUS.MODYFING, budgetList, requiredList);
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
        /// 削除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Erasure(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                //前回の検索条件に戻す。
                var query = Session.GetHistory().Recovery(model.ScreenId);
                model.Query = (L0402Model.L0402Query)query;
                MessageModel msg = null;
                //セッション情報を取得する。
                //管理者権限
                bool isAdmin = Session.GetAdminAuth();
                //更新予算単位
                string[] budgetList = Session.GetUpdBudget();
                int done = st.DeleteData(model, Session.GetUser().UserUid, SystemConst.ASSETS_STATUS.MODYFING, isAdmin, budgetList);
                if (done > 0)
                    //正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0063, done.ToString());
                else if (done == 0)
                    //対象データなし
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
                else
                    //排他エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                ViewData.SetOnLoadMessage(msg);
                //バックアップしないで検索
                setBasicCondition(model);
                st.Search(model);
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
        /// 承認
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Approve(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //承認予算単位
                string[] budgetList = Session.GetAutBudget();
                string[] requiredList = new string[0];
                UpdateStatusImpl(model, new string[] { SystemConst.ASSETS_STATUS.REQUEST }, SystemConst.ASSETS_STATUS.DEP_APPROVED, budgetList, requiredList);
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
        public ActionResult Kaijo(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //承認予算単位
                string[] budgetList = Session.GetAutBudget();
                string[] requiredList = new string[0];
                UpdateStatusImpl(model, new string[] { SystemConst.ASSETS_STATUS.DEP_APPROVED }, SystemConst.ASSETS_STATUS.MODYFING, budgetList, requiredList);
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
        public ActionResult KApprove(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //管理権限の為、予算単位不要
                string[] budgetList = new string[0];
                string[] requiredList = new string[0];
                UpdateStatusImpl(model, new string[] { SystemConst.ASSETS_STATUS.DEP_APPROVED }, SystemConst.ASSETS_STATUS.ACC_APPROVED, budgetList, requiredList);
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
        public ActionResult KKaijo(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                //管理権限の為、予算単位不要
                string[] budgetList = new string[0];
                string[] requiredList = new string[0];
                string[] curStatus = new string[] { SystemConst.ASSETS_STATUS.ACC_APPROVED, SystemConst.ASSETS_STATUS.OUTPUT };
                UpdateStatusImpl(model, curStatus, SystemConst.ASSETS_STATUS.MODYFING, budgetList, requiredList);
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
        /// <param name="model"></param>
        /// <param name="curStatus"></param>
        /// <param name="newStatus"></param>
        /// <param name="budgetList">対象予算単位リスト</param>
        /// <param name="requiredList">必須項目カラムリスト</param>
        public void UpdateStatusImpl(L0402Model model, string[] curStatus, string newStatus, string[] budgetList, string[] requiredList)
        {
            // トランザクション
            L0402Transaction st = new L0402Transaction(this.Dao);
            //前回の検索条件に戻す。
            var query = Session.GetHistory().Recovery(model.ScreenId);
            model.Query = (L0402Model.L0402Query)query;
            bool isErr = false;
            MessageModel msg = null;
            //セッション情報を取得する。
            //管理者権限
            bool isAdmin = Session.GetAdminAuth();
            string errKeyCode = string.Empty;
            if (requiredList.Length > 0)
            {
                //入力チェックを実施
                bool isRepayErr = false;
                errKeyCode = st.ChkUpdateDataRequired(model, curStatus, isAdmin, budgetList, requiredList, ref isRepayErr);
                if (!string.IsNullOrEmpty(errKeyCode))
                {
                    //必須項目未登録
                    string sAssets_no = string.Empty;
                    string sRevision = string.Empty;
                    //キー分割
                    if (errKeyCode.Length > 2)
                    {
                        sAssets_no = errKeyCode.Substring(0, errKeyCode.Length - 2);
                        sRevision = errKeyCode.Substring(errKeyCode.Length - 2, 2);
                    }
                    //必須項目未登録
                    isErr = true;
                    if (isRepayErr)
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W1146, sAssets_no, sRevision);
                    else
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W1119, sAssets_no, sRevision);
                }
            }
            if (!isErr)
            {
                // 固定資産金額に振り分けられた伝票の中で、振分金額が検収金額を超える伝票を含む場合は警告エラーとする。
                errKeyCode = st.ChkDividedAmt(model, Session.GetUser().UserUid, isAdmin, budgetList);
                if (!string.IsNullOrEmpty(errKeyCode))
                {
                    //必須項目未登録
                    string assets_no = string.Empty;
                    string revision = string.Empty;
                    string orderNum = string.Empty;
                    //キー分割
                    if (errKeyCode.Length > 8)
                    {
                        isErr = true;
                        assets_no = errKeyCode.Substring(0, 6);
                        revision = errKeyCode.Substring(6, 2);
                        orderNum = errKeyCode.Substring(8);
                        msg = st.GetMessage(SystemConst.MESSAGE_ID.W1147, assets_no, revision, orderNum.Trim());
                    }
                }
            }
            if (!isErr)
            {
                int done = st.UpdateStatus(model, Session.GetUser().UserUid, curStatus, newStatus, isAdmin, budgetList);
                if (done > 0)
                    //正常終了
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.I0062, done.ToString());
                else if (done == 0)
                    //対象データなし
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
                else
                    //排他エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
            }
            ViewData.SetOnLoadMessage(msg);
            //バックアップしないで検索
            setBasicCondition(model);
            st.Search(model);
        }

        /// <summary>
        /// 連携ファイル出力事前更新
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult UpdateFileOut(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                //検索結果を前回検索時の状態に戻す
                if (Session[SystemConst.SESSION_KEY.L0402_RESULT] == null)
                    model.Result = new L0402Model.L0402Result();
                else
                    model.Result = (L0402Model.L0402Result)Session[SystemConst.SESSION_KEY.L0402_RESULT];
                //ページ情報を退避
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                //印刷指定
                model.Query.F_FILE_OUT = true;
                MessageModel msg = null;
                setBasicCondition(model);
                //連携ファイル用データ取得（ページングしない）
                st.FileOutSearch(model);
                bool isError = false;
                //if (model.Query.TotalCount == 0)
                if (model.OutResult.Table.Rows.Count == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
                    ViewData.SetOnLoadMessage(msg);
                    isError = true;
                }
                else
                {
                    var firstRow = model.OutResult.Table.AsEnumerable().Where(dr => dr["IS_FILE_OUT"].ToString() == "0" && (dr["L201_STATUS"].ToString().CompareTo(SystemConst.ASSETS_STATUS.COOPERATED) >= 1)).FirstOrDefault();
                    if (firstRow != null)
                    {
                        SetError("TopMenuButton_UpdateFileOut", SystemConst.MESSAGE_ID.W1145, firstRow["L201_ASSETS_NO"].ToString(), firstRow["L201_REVISION"].ToString());
                        errorModels.MsgKbn = MsgType.W.ToString();
                        SaveError();
                        isError = true;
                    }
                }
                if (isError)
                {
                    //ページ情報を前回検索時の状態に戻す
                    model.Query.TotalCount = totalCount;
                    model.Query.CurrentPage = currentPage;
                    model.Query.PerPage = perPage;
                    return View("Index", model);
                }
                //連携ファイル出力更新
                int done = st.UpdateFileOut(model, Session.GetUser().UserUid);
                if (done == 0)
                    //対象データなし
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0003);
                else if (done < 0)
                    //排他エラー
                    msg = st.GetMessage(SystemConst.MESSAGE_ID.W0130);
                if (done <= 0)
                {
                    //データ更新でエラーの場合エラーメッセージを表示
                    ViewData.SetOnLoadMessage(msg);
                    return View("Index", model);
                }
                //バックアップしないで検索
                setBasicCondition(model);
                //ロードアクション指定
                ViewData[SystemConst.VIEWDATA_KEY.ONLOAD_SERVER_ACTION] = "AccountingFileDownload";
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
        /// 出力（連携）：会計連携用データ出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult AccountingFileDownload(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                st.LoadColumnVisible(model.OutResult, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0402);
                //検索結果を前回検索時の状態に戻す
                if (Session[SystemConst.SESSION_KEY.L0402_RESULT] == null)
                    model.Result = new L0402Model.L0402Result();
                else
                    model.Result = (L0402Model.L0402Result)Session[SystemConst.SESSION_KEY.L0402_RESULT];
                //ページ情報を退避
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                //条件を追加変更
                model.Query.F_FILE_OUT = true;
                setBasicCondition(model);
                //連携ファイル用データ取得（ページングしない）
                st.FileOutSearch(model);
                bool isError = false;
                if (model.OutResult.Table.Rows.Count == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    isError = true;
                }
                else
                {
                    var firstRow = model.OutResult.Table.AsEnumerable().Where(dr => dr["IS_FILE_OUT"].ToString() == "0" && (dr["L201_STATUS"].ToString().CompareTo(SystemConst.ASSETS_STATUS.COOPERATED) >= 1)).FirstOrDefault();
                    if (firstRow != null)
                    {
                        SetError("TopMenuButton_UpdateFileOut", SystemConst.MESSAGE_ID.W1145, firstRow["L201_ASSETS_NO"].ToString(), firstRow["L201_REVISION"].ToString());
                        errorModels.MsgKbn = MsgType.W.ToString();
                        SaveError();
                        isError = true;
                    }
                }
                if (isError)
                {
                    //ページ情報を前回検索時の状態に戻す
                    model.Query.TotalCount = totalCount;
                    model.Query.CurrentPage = currentPage;
                    model.Query.PerPage = perPage;
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0402).Title;
                // ファイルを読み込むバイト型配列を作成する
                byte[] bs = ExcelUtil.CreateSimpleReport(model.OutResult, title);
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
        /// 出力
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Download(L0402Model model)
        {
            LogUtil.MethodStart();
            try
            {
                // TotalCount/CurrentPage/PerPageをバックアップ
                int totalCount = model.Query.TotalCount;
                int currentPage = model.Query.CurrentPage;
                int perPage = model.Query.PerPage;
                // トランザクション
                L0402Transaction st = new L0402Transaction(this.Dao);
                st.LoadColumnVisible(model.Result, Session.GetUser().UserUid, SystemConst.SCREEN_ID.L0402);
                //全件取得（ページングしない）
                setBasicCondition(model);
                st.Search(model, true);
                if (model.Query.TotalCount == 0)
                {
                    //データなしの場合はエラーメッセージを表示
                    SetError("TopMenuButton_Download", SystemConst.MESSAGE_ID.W0003);
                    errorModels.MsgKbn = MsgType.W.ToString();
                    SaveError();
                    if (Session[SystemConst.SESSION_KEY.L0402_RESULT] == null)
                        //検索結果を初期化する。
                        model.Result = new L0402Model.L0402Result();
                    else
                    {
                        //前回の検索結果がセッションに存在する場合は復元する。
                        model.Result = (L0402Model.L0402Result)Session[SystemConst.SESSION_KEY.L0402_RESULT];
                        // TotalCount/CurrentPage/PerPageを戻す。
                        model.Query.TotalCount = totalCount;
                        model.Query.CurrentPage = currentPage;
                        model.Query.PerPage = perPage;
                    }
                    return View("Index", model);
                }
                var title = Session.GetMenu().GetItem(SystemConst.SCREEN_ID.L0402).Title;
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
                L0402Model model = new L0402Model();
                if (filterContext.Result != null)
                {
                    var result = filterContext.Result as ViewResultBase;
                    if (result != null) model = result.Model as L0402Model;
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
                L0402Transaction st = new L0402Transaction(this.Dao);
                //ステータスマスタ
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.ASSETS_STATUS));
                //作成元
                ViewData.AddCodeMaster(st.GetCodeMaster(SystemConst.DIV_NO.ASSETS_SRC));
                var topMenu = ViewData.GetTopMenu();
                if (topMenu != null)
                {
                    bool disableUpd = (!adminAuth & updBudgetList.Length == 0);
                    topMenu.AddBumonButton("Revise", SystemConst.HEADER_BUTTON.REVISE, disableUpd);
                    topMenu.AddBumonButton("Apply", SystemConst.HEADER_BUTTON.SHOKYAKU_APPLY, disableUpd);
                    topMenu.AddBumonButton("ApplyCancel", SystemConst.HEADER_BUTTON.APPLY_CANCEL, disableUpd);
                    topMenu.AddBumonButton("Erasure", SystemConst.HEADER_BUTTON.ERASURE, disableUpd);
                    bool disableAut = ((!adminAuth & !autAuth) | (!adminAuth & autBudgetList.Length == 0));
                    topMenu.AddBumonButton("Approve", SystemConst.HEADER_BUTTON.BUMON_APPROVE, disableAut);
                    topMenu.AddBumonButton("Kaijo", SystemConst.HEADER_BUTTON.BUMON_RELEASE, disableAut);
                    topMenu.AddKeiriButton("KApprove", SystemConst.HEADER_BUTTON.KEIRI_APPROVE, !adminAuth);
                    topMenu.AddKeiriButton("KKaijo", SystemConst.HEADER_BUTTON.KEIRI_RELEASE, !adminAuth);
                    topMenu.AddButton("UpdateFileOut", SystemConst.HEADER_BUTTON.OUT_FILE, !adminAuth);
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

        #endregion

    }
}