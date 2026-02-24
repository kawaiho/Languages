using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Web;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// 日付ユーティリティ
    /// </summary>
    public static class SessionUtil
    {

        #region メソッド

        /// <summary>
        /// ユーザ情報を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static UserModel GetUser(this HttpSessionStateBase session)
        {
            return (UserModel)session[SystemConst.SESSION_KEY.USER_INFO];
        }

        /// <summary>
        /// ユーザ名を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string GetUserName(this HttpSessionStateBase session)
        {
            var user = SessionUtil.GetUser(session);
            return user == null ? string.Empty : user.UserName;
        }

        /// <summary>
        /// 組織名を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string GetOrgName(this HttpSessionStateBase session)
        {
            var user = SessionUtil.GetUser(session);
            return user == null ? string.Empty : user.OrganizationName;
        }

        /// <summary>
        /// ユーザ権限を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string GetUserRole(this HttpSessionStateBase session)
        {
            var user = SessionUtil.GetUser(session);
            return user == null ? string.Empty : user.PostUid;
        }

        /// <summary>
        /// 画面メニュー情報を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static ScreenMenuModel GetMenu(this HttpSessionStateBase session)
        {
            return (ScreenMenuModel)session[SystemConst.SESSION_KEY.SCREEN_MENU];
        }

        /// <summary>
        /// 画面名を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <param name="id"></param>
        /// <returns></returns>
        public static string GetMenuTitle(this HttpSessionStateBase session , string id )
        {
            var menu = SessionUtil.GetMenu(session);
            var item = (menu == null ? null : menu.GetItem(id));
            return item == null ? string.Empty : item.Title;
        }

        /// <summary>
        /// バッチ情報を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static BatchModel GetBatch(this HttpSessionStateBase session)
        {
            return (BatchModel)session[SystemConst.SESSION_KEY.BATCH_INFO];
        }

        /// <summary>
        /// メッセージ情報を取得する
        /// </summary>
        /// <param name="session">セッション情報</param>
        /// <returns></returns>
        public static IDictionary<string, MessageModel> GetMessageMap(this HttpSessionStateBase session)
        {
            return (IDictionary<string, MessageModel>)session[SystemConst.SESSION_KEY.MESSAGE];
        }

        /// <summary>
        /// 画面遷移履歴を取得する
        /// </summary>
        /// <param name="session">セッション情報</param>
        /// <returns></returns>
        public static BackupHistoryModel GetHistory(this HttpSessionStateBase session)
        {
            return (BackupHistoryModel)session[SystemConst.SESSION_KEY.HISTORY];
        }

        /// <summary>
        /// 事業計画周期を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string GetCycle(this HttpSessionStateBase session)
        {
            var cycle = session[SystemConst.SESSION_KEY.CYCLE];
            return (cycle == null ? SystemConst.BP_CYCLE.QUARTER : cycle.ToString());
        }

        /// <summary>
        /// 事業計画周期名称を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string GetCycleName(this HttpSessionStateBase session)
        {
            var cycleName = session[SystemConst.SESSION_KEY.CYCLE_NAME];
            return (cycleName == null ? "四半期" : cycleName.ToString());
        }

        /// <summary>
        /// 管理者権限を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static bool GetAdminAuth(this HttpSessionStateBase session)
        {
            var adminauth = session[SystemConst.SESSION_KEY.IS_ADM];
            return (adminauth == null ? false : (bool)adminauth);
        }

        /// <summary>
        /// 承認権限を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static bool GetAutAuth(this HttpSessionStateBase session)
        {
            var user = GetUser(session);
            return (user == null ? false : (bool)user.AuthFlag);
        }

        /// <summary>
        /// 参照権限を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static bool GetRefAuth(this HttpSessionStateBase session)
        {
            var refauth = session[SystemConst.SESSION_KEY.REF_AUTH];
            return (refauth == null ? false : (bool)refauth);
        }

        /// <summary>
        /// 参照可能予算単位を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string[] GetRefBudget(this HttpSessionStateBase session)
        {
            var refBudget = session[SystemConst.SESSION_KEY.REF_BUDGET];
            return (refBudget == null ? new string[0] : (string[])refBudget);
        }

        /// <summary>
        /// 更新可能予算単位を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string[] GetUpdBudget(this HttpSessionStateBase session)
        {
            var updBudget = session[SystemConst.SESSION_KEY.UPD_BUDGET];
            return (updBudget == null ? new string[0] : (string[])updBudget);
        }

        /// <summary>
        /// 承認可能予算単位を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string[] GetAutBudget(this HttpSessionStateBase session)
        {
            var autBudget = session[SystemConst.SESSION_KEY.AUT_BUDGET];
            return (autBudget == null ? new string[0] : (string[])autBudget);
        }

        /// <summary>
        /// 参照可能発注予算単位を取得する
        /// </summary>
        /// <param name="session"></param>
        /// <returns></returns>
        public static string[] GetIssueBudget(this HttpSessionStateBase session)
        {
            var refIssueBudget = session[SystemConst.SESSION_KEY.REF_ISSUE_BUDGET];
            return (refIssueBudget == null ? new string[0] : (string[])refIssueBudget);
        }

        #endregion

    }
}