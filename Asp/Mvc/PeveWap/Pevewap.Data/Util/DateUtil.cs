using System;
using System.Globalization;
using System.Web.Mvc;
using Tisviz.Core.Const;
using Tisviz.Core.Util;

namespace Tisvari.Web.Core.Util
{

    /// <summary>
    /// 日付ユーティリティ
    /// </summary>
    public static class DateUtil
    {

        /// <summary>
        /// 日付文字列を日付型に変換
        /// </summary>
        /// <param name="stringYMD">日付文字列</param>
        /// <param name="lang">言語</param>
        /// <returns></returns>
        public static DateTime GetDate(string stringYMD, string lang)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // 日本語の場合
            if (SystemConst.LANG_JA.Equals(lang))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return DateTime.ParseExact(stringYMD, SystemConst.DATE_FORMAT_JA, null);
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            // 英語の場合
            return DateTime.ParseExact(stringYMD, SystemConst.DATE_FORMAT_INPUT_EN, null);

        }

        /// <summary>
        /// 日付を文字列型に変換
        /// </summary>
        /// <param name="dt">日付</param>
        /// <param name="lang">言語</param>
        /// <returns></returns>
        public static string GetDDateString(DateTime? dt, string lang, bool inputFlg = false)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            if (dt == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return string.Empty;
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return GetDateString((DateTime)dt, lang, inputFlg);

        }

        /// <summary>
        /// 日付を文字列型に変換
        /// </summary>
        /// <param name="dt">日付</param>
        /// <param name="lang">言語</param>
        /// <param name="inputFlg">入力値フラグ</param>
        /// <returns></returns>
        public static string GetDateString(DateTime dt, string lang, bool inputFlg)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string value = string.Empty;

            if (lang.Equals(SystemConst.LANG_JA))
            {
                value = dt.ToString(SystemConst.DATE_FORMAT_JA);
            }
            else
            {
                if (inputFlg)
                {
                    value = dt.ToString(SystemConst.DATE_FORMAT_INPUT_EN);
                }
                else
                {
                    value = dt.ToString(SystemConst.DATE_FORMAT_OUTPUT_EN, new CultureInfo("en-US"));
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return value;
        }

        /// <summary>
        /// 日付を文字列型に変換
        /// </summary>
        /// <param name="dt">日付</param>
        /// <param name="ViewData">ViewData</param>
        /// <param name="inputFlg">入力値フラグ</param>
        /// <returns></returns>
        public static string GetDateString<TModel>(DateTime? dt, ViewDataDictionary<TModel> ViewData, bool inputFlg = false)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // 日付変換
            if (dt != null)
            {
                string lang = (string)ViewData[SystemConst.LANG];

                LogUtil.WriteEndMethod();       //メソッド終了
                
                return GetDateString((DateTime)dt, lang, inputFlg);
            }

            return string.Empty;
        }

    }

}
