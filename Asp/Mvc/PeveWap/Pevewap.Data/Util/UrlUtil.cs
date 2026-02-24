using System.Collections.Generic;
using System.Web.Routing;
using Tisviz.Core.Util;

namespace Tisvari.Web.Core.Util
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
            LogUtil.WriteStartMethod();     //メソッド開始
            
            string url = string.Empty;

            if (!string.IsNullOrEmpty(pageURL))
            {

                if (routeValues != null)
                {

                    RouteValueDictionary routeValueDictionary = new RouteValueDictionary(routeValues);

                    url = pageURL;

                    url += "?";

                    bool start = false;

                    foreach (KeyValuePair<string, object> routeElement in routeValueDictionary)
                    {
                        if (!start)
                        {
                            start = true;
                        }
                        else if (start)
                        {
                            url += "&";
                        }

                        url += string.Concat(routeElement.Key, "=" + routeElement.Value);
                    }

                }

            }
        
            LogUtil.WriteEndMethod();       //メソッド終了

            return url;
        }

    }

}
