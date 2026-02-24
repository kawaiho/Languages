using Pevewap.Core.Const;
using Pevewap.Core.Util;
using System;
using System.Configuration;
using System.Web.Mvc;
using System.Web.Routing;

namespace Pevewap.Web
{
    /// <summary>
    /// アプリケーション基本クラス
    /// </summary>
    public class MvcApplication : System.Web.HttpApplication
    {

        #region メソッド

        /// <summary>
        /// RegisterGlobalFilters
        /// </summary>
        /// <param name="filters"></param>
        public static void RegisterGlobalFilters(GlobalFilterCollection filters)
        {
            LogUtil.MethodStart();
            filters.Add(new HandleErrorAttribute());
            LogUtil.MethodExit();
        }

        /// <summary>
        /// RegisterRoutes
        /// </summary>
        /// <param name="routes"></param>
        public static void RegisterRoutes(RouteCollection routes)
        {
            LogUtil.MethodStart();
            routes.IgnoreRoute("{resource}.axd/{*pathInfo}");
            string appName = ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.APP_ROOT_NAME];
            routes.MapRoute(
                appName,
                "{controller}/{action}/{id}",
                new { controller = SystemConst.SCREEN_ID.L0000, action = "Load", id = UrlParameter.Optional }
            );
            LogUtil.MethodExit();
        }

        /// <summary>
        /// アプリケーション起動時
        /// </summary>
        protected void Application_Start()
        {
            LogUtil.MethodStart();
            AreaRegistration.RegisterAllAreas();
            RegisterGlobalFilters(GlobalFilters.Filters);
            RegisterRoutes(RouteTable.Routes);
            LogUtil.MethodExit();
        }

        /// <summary>
        /// 例外発生時
        /// </summary>
        /// <param name="sender"></param>
        /// <param name="e"></param>
        protected void Application_Error(object sender, EventArgs e)
        {
            var exception = Server.GetLastError();
            LogUtil.Fatal("例外エラー発生", exception);
        }

        #endregion

    }
}