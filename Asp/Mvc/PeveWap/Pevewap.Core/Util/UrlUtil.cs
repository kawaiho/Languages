using System.Collections.Generic;
using System.Web.Routing;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// URLユーティリティ
    /// </summary>
    public static class UrlUtil
    {

        /// <summary>
        /// URLを生成する
        /// </summary>
        /// <param name="pageURL">遷移先URL</param>
        /// <param name="routeValues">URLパラメータ</param>
        /// <returns>URL</returns>
        public static string GetURL(string pageURL, object routeValues)
        {
            LogUtil.MethodStart();
            string url = string.Empty;
            if (!string.IsNullOrEmpty(pageURL))
            {
                if (routeValues != null)
                {
                    RouteValueDictionary routeValueDictionary = new RouteValueDictionary(routeValues);
                    url = pageURL + "?";
                    bool start = false;
                    foreach (KeyValuePair<string, object> routeElement in routeValueDictionary)
                    {
                        if (!start)
                            start = true;
                        else if (start)
                            url += "&";
                        url += string.Concat(routeElement.Key, "=" + routeElement.Value);
                    }
                }
            }
            LogUtil.MethodExit();
            return url;
        }

    }
}