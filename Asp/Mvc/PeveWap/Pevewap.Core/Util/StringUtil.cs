using System;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// 文字列ユーティリティ
    /// </summary>
    public static class StringUtil
    {

        #region メソッド

        /// <summary>
        /// 文字列に変換して返します。NULLなら空文字を返します。
        /// </summary>
        /// <param name="obj">対象オブジェクト</param>
        /// <returns>文字列</returns>
        public static string ToStr(object obj)
        {
            if (obj == null || obj == DBNull.Value)
                return string.Empty;
            else
                return obj.ToString();
        }

        /// <summary>
        /// DBの値をフォーム用の値に変換して返します。
        /// </summary>
        /// <param name="obj"></param>
        /// <returns></returns>
        public static string ToFormVal(object obj)
        {
            string ans = ToStr(obj);
            if (ans == " ") ans = string.Empty;
            return ans;
        }

        /// <summary>
        /// 日付を指定フォーマットの文字列に変換して返します。NULLなら空文字を返します。
        /// </summary>
        /// <param name="obj">対象オブジェクト</param>
        /// <param name="format">フォーマット</param>
        /// <returns>文字列</returns>
        public static string ToDateStr(object obj, string format)
        {
            if (obj == null || obj == DBNull.Value)
                return string.Empty;
            else
                return Convert.ToDateTime(obj).ToString(format);
        }

        /// <summary>
        /// DB登録用の値に変換します。（文字列型）
        /// </summary>
        /// <param name="val"></param>
        /// <returns></returns>
        public static string ToDbStrVal(object val)
        {
            return (ToStr(val) == string.Empty ? " " : ToStr(val));
        }

        /// <summary>
        /// DB登録用の値に変換します。（FLAG列）
        /// </summary>
        /// <param name="val"></param>
        /// <returns></returns>
        public static string ToDbFlagVal(bool val)
        {
            return (val ? "Y" : " ");
        }

        /// <summary>
        /// DB登録用の値に変換します。（int32型）
        /// </summary>
        /// <param name="val"></param>
        /// <returns></returns>
        public static int ToDbVal(object val)
        {
            return ToInt(val);
        }

        /// <summary>
        /// DB登録用の値に変換します。（int64型）
        /// </summary>
        /// <param name="val"></param>
        /// <returns></returns>
        public static long ToDbValForLong(object val)
        {
            return ToLong(val);
        }

        /// <summary>
        /// DB登録用の値に変換します。（decimal型）
        /// </summary>
        /// <param name="val"></param>
        /// <returns></returns>
        public static decimal ToDbValForDecimal(object val)
        {
            return ToDecimal(val);
        }

        /// <summary>
        /// 数値に変換して返します。NULLなら0を返します。
        /// </summary>
        /// <param name="obj"></param>
        /// <returns></returns>
        public static int ToInt(object obj)
        {
            if (obj == null || obj == DBNull.Value)
                return 0;
            else
                return Convert.ToInt32(obj);
        }

        /// <summary>
        /// 数値に変換して返します。NULLなら0を返します。
        /// </summary>
        /// <param name="obj"></param>
        /// <returns></returns>
        public static long ToLong(object obj)
        {
            if (obj == null || obj == DBNull.Value)
                return 0;
            else
                return Convert.ToInt64(obj);
        }
        /// <summary>
        /// 数値に変換して返します。NULL、String.empty、空白なら0を返します。
        /// </summary>
        /// <param name="val">文字列</param>
        /// <returns></returns>
        public static long ToLong(string val)
        {
            if (string.IsNullOrWhiteSpace(val))
                return 0;
            else
                return Convert.ToInt64(val);
        }
        /// <summary>
        /// 数値に変換して返します。NULLなら0を返します。
        /// </summary>
        /// <param name="obj"></param>
        /// <returns></returns>
        public static decimal ToDecimal(object obj)
        {
            if (obj == null || obj == DBNull.Value)
                return 0;
            else
                return Convert.ToDecimal(obj);
        }

        /// <summary>
        /// DB登録用に伝票番号を変換して返します。
        /// </summary>
        /// <param name="orderNum"></param>
        /// <returns></returns>
        public static string ToDbOrderNum(string orderNum)
        {
            //一旦、渡された値の空白を除去する。
            string result = orderNum.Trim();
            //12文字の場合は、20文字となるように左に空白を詰める。
            if (result.Length == 12) result = result.PadLeft(20, ' ');
            return result;
        }

        #endregion

    }
}