using Pevewap.Core.Const;
using Pevewap.Core.Controllers;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using Pevewap.Web.Transaction;
using System.Data;
using System.Web.Mvc;

namespace Pevewap.Web.Controllers
{
    /// <summary>
    /// ログイン画面
    /// </summary>
    public class L0000Controller : BaseController
    {

        #region メソッド

        /// <summary>
        /// 初期表示
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Load(L0000Model model)
        {
            // トランザクション
            L0000Transaction trans = new L0000Transaction(this.Dao);
            // バッチ情報を取得し、セッションに設定する。
            BatchModel batch = trans.GetBatchInfo();
            Session[SystemConst.SESSION_KEY.BATCH_INFO] = batch;
            // 参照権限保有役職コードを取得する。
            DataTable refpost = trans.GetRefPost();
            string postCode = Session.GetUser().PostCode;
            DataRow[] selectRefPost = null;
            bool canReference = false;
            if (refpost != null)
                selectRefPost = refpost.Select(string.Format("DIV_DTL_NO_NAME='{0}'", postCode));
            if (selectRefPost != null && selectRefPost.Length > 0)
                // 参照権限あり
                canReference = true;
            Session[SystemConst.SESSION_KEY.REF_AUTH] = canReference;
            // 汎用マスタより現在の周期を取得し、セッションに設定する。
            DataTable curCycle = trans.GetCurrentCycle();
            if (curCycle != null && curCycle.Rows.Count > 0)
            {
                Session[SystemConst.SESSION_KEY.CYCLE] = curCycle.Rows[0]["CYCLE"].ToString();
                Session[SystemConst.SESSION_KEY.CYCLE_NAME] = curCycle.Rows[0]["CYCLE_NAME"].ToString();
            }
            // 汎用マスタより管理者権限を持つ部署コードを取得する。
            DataTable adminDepCode = trans.GetCodeKey2(SystemConst.CODE_KEY1.IBM_ADMIN_DEP_CODE);
            string depCode = Session.GetUser().OrganizationCode;
            DataRow[] selectAdminDepCode = null;
            bool isAdmin = false;
            if (adminDepCode != null)
                selectAdminDepCode = adminDepCode.Select(string.Format("CODE_KEY2='{0}'", depCode));
            if (selectAdminDepCode != null && selectAdminDepCode.Length > 0)
                // 管理者権限あり
                isAdmin = true;
            Session[SystemConst.SESSION_KEY.IS_ADM] = isAdmin;
            // 汎用マスタよりバッチ実行可能日数を取得する。
            DataTable batPracticalDays = trans.GetCharactersShort1(SystemConst.CODE_KEY1.IBM_BAT_PRACTICAL_DAYS);
            if (batPracticalDays != null && batPracticalDays.Rows.Count > 0)
                Session[SystemConst.SESSION_KEY.BAT_PRACTICAL_DAYS] = batPracticalDays.Rows[0]["CHARACTERS_SHORT1"].ToString();
            // 汎用マスタより見積添付ファイル保存先ルートパスを取得する。
            Session[SystemConst.SESSION_KEY.ATTACHED_FILE_ROOT_PATH] = trans.GetCharactersLong1To5(SystemConst.CODE_KEY1.IBM_ATTACHED_FILE_ROOT_PATH);
            // 予算単位を設定する
            if (!isAdmin)
            {
                // 管理者権限がTRUEのユーザは処理しない。
                // セッションからユーザコード、当年度を取得する。
                string userId = Session.GetUser().UserUid;
                string currentYear = Session.GetBatch().CurrentYear;
                if (!canReference)
                {
                    // 参照権限がTRUEのユーザは処理しない。
                    // 参照可能予算単位を取得し、セッションに設定する。
                    string[] refBudget = trans.GetBudget(depCode, userId, currentYear);
                    Session[SystemConst.SESSION_KEY.REF_BUDGET] = refBudget;
                    // 参照可能発注予算単位を取得し、セッションに設定する。
                    string[] refIssueBudget = trans.GetIssueBudget(depCode, userId, currentYear);
                    Session[SystemConst.SESSION_KEY.REF_ISSUE_BUDGET] = refIssueBudget;
                }
                // 更新可能予算単位を取得し、セッションに設定する。
                string[] updBudget = trans.GetBudget(depCode, userId, currentYear, "Y");
                Session[SystemConst.SESSION_KEY.UPD_BUDGET] = updBudget;
                // 更新可能発注予算単位を取得し、セッションに設定する。
                string[] updIssueBudget = trans.GetIssueBudget(depCode, userId, currentYear, "Y");
                Session[SystemConst.SESSION_KEY.UPD_ISSUE_BUDGET] = updIssueBudget;
                // 承認可能予算単位を取得し、セッションに設定する。
                bool canAppr = Session.GetAutAuth();
                if (canAppr)
                {
                    // 承認権限がTRUEのみ処理する。
                    string[] autBudget = trans.GetAuthBudget(depCode, userId, currentYear);
                    Session[SystemConst.SESSION_KEY.AUT_BUDGET] = autBudget;
                }
            }
            //メニューの取得
            BaseTransaction common = new BaseTransaction(this.Dao);
            Session[SystemConst.SESSION_KEY.SCREEN_MENU] = common.GetMenuModel(postCode, isAdmin);
            //遷移履歴をクリア
            Session.GetHistory().Clear();
            return View("Index", model);
        }

        /// <summary>
        /// ログイン
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        public ActionResult Login(L0000Model model)
        {
            LogUtil.MethodStart();
            // セッション情報を初期化
            Session.Clear();
            // トランザクション
            L0000Transaction trans = new L0000Transaction(this.Dao);
            // URLパラメータからユーザID、組織IDを取得する。
            string memberCode = model.MBR_CODE;
            string depCode = model.DEP_CODE;
            LogUtil.Info("memberCode:" + memberCode);
            LogUtil.Info("depCode:" + depCode);
            // ユーザ情報を取得する。
            UserModel user = null;
            if (!string.IsNullOrEmpty(memberCode) && !string.IsNullOrEmpty(depCode))
                user = trans.GetUserInfo(memberCode, depCode);
            Session[SystemConst.SESSION_KEY.USER_INFO] = user;
            LogUtil.MethodExit();
            if (user == null)
                Response.Redirect(string.Format("~/{0}/UnknownUser", SystemConst.SCREEN_ID.ERROR), true);
            else
                Response.Redirect(string.Format("~/{0}", SystemConst.SCREEN_ID.L0000), false);
            return null;
        }

        /// <summary>
        /// セッションタイムアウト
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>ActionResult</returns>
        public ActionResult Timeout(L0000Model model)
        {
            LogUtil.MethodStart();
            return View("Index", model);
        }

        #endregion

    }
}