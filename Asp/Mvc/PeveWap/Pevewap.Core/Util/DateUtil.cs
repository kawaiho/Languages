using System;
using System.Text.RegularExpressions;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// 日付ユーティリティ
    /// </summary>
    public static class DateUtil
    {

        /// <summary>
        /// 日付を文字列型に変換
        /// </summary>
        /// <param name="dt">日付</param>
        /// <param name="lang">言語</param>
        /// <param name="inputFlg"></param>
        /// <returns></returns>
        public static string GetDDateString(DateTime? dt, string lang, bool inputFlg = false)
        {
            // 値が何も設定されていない場合
            if (dt == null)
            {
                LogUtil.MethodExit();
                return string.Empty;
            }
            //return GetDateString((DateTime)dt, lang, inputFlg);
            return string.Empty;
        }

        /// <summary>
        /// システムの最大日付を取得する。
        /// </summary>
        /// <returns></returns>
        public static DateTime GetMaxDate()
        {
            return new DateTime(2099, 12, 31);
        }

        /// <summary>
        /// システムの最小日付を取得する。
        /// </summary>
        /// <returns></returns>
        public static DateTime GetMinDate()
        {
            return new DateTime(1800, 1, 1);
        }

        /// <summary>
        /// 作成終了年月を取得する。
        /// </summary>
        /// <param name="currentYM">当年月</param>
        /// <param name="cycle">周期 "M":月、"Q":四半期、"H":半年</param>
        /// <returns>作成終了年月</returns>
        public static string GetPlanEnd(string currentYM, string cycle)
        {
            int resultYM;
            if (currentYM.Length != 6 || !int.TryParse(currentYM, out resultYM))
                return currentYM;
            string currentYMD = string.Format("{0}/{1}/{2}", currentYM.Substring(0, 4), currentYM.Substring(4, 2), "01");
            DateTime result;
            if (!DateTime.TryParse(currentYMD, out result))
                return currentYM;
            int addMonth = 0;
            if (cycle == "M")
                // 周期：月
                addMonth = 0;
            else if (cycle == "Q")
                // 周期：四半期
                addMonth = 2;
            else if (cycle == "H")
                // 周期：半年
                addMonth = 5;
            return result.AddMonths(addMonth).ToString("yyyyMM");
        }

        /// <summary>
        /// YYYY/MMの文字列が日付を示しているか
        /// </summary>
        /// <param name="ym">yyyy/MM</param>
        /// <returns>true:日付 false:日付ではない文字列</returns>
        public static bool IsDateYM(string ym)
        { 
            // 日付フォーマットかチェック
            bool isDate = Regex.IsMatch(ym, "([0-9]{4})/([0-9]{1,2})");
            if (isDate)
            {
                DateTime result;
                if (!DateTime.TryParse(ym, out result)) isDate = false;
            }
            return isDate;
        }

        /// <summary>
        /// YYYY/MM/DDの文字列が日付を示しているか
        /// </summary>
        /// <param name="ymd">yyyy/MM/dd</param>
        /// <returns>true:日付 false:日付ではない文字列</returns>
        public static bool IsDateYMD(string ymd)
        {
            // 日付フォーマットかチェック
            bool isDate = Regex.IsMatch(ymd, "([0-9]{4})/([0-9]{1,2})/([0-9]{1,2})");
            if (isDate)
            {
                DateTime result;
                if (!DateTime.TryParse(ymd, out result)) isDate = false;
            }
            return isDate;
        }

    }
}