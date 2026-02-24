using System.Text.RegularExpressions;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// 検証ユーティリティ
    /// </summary>
    public class ValidateUtil
    {

        #region メソッド

        /// <summary>
        /// 文字列のバイト数を返します
        /// </summary>
        /// <param name="target">対象文字列</param>
        /// <returns>バイト数</returns>
        public static int LenB(string target)
        {
            return (target == null ? 0 : System.Text.Encoding.GetEncoding("Shift_JIS").GetByteCount(target));
        }

        /// <summary>
        /// 数値判定
        /// </summary>
        /// <param name="str">検査対象文字列</param>
        /// <param name="intFlg">整数値フラグ</param>
        /// <returns>チェック判定</returns>
        public static bool IsNumeric(string str, bool intFlg = false)
        {
            LogUtil.MethodStart();
            // 空白の場合 処理なし
            if (string.IsNullOrEmpty(str))
            {
                LogUtil.MethodExit();
                return true;
            }
            LogUtil.MethodExit();
            if (!intFlg)
            {
                double dNullable;
                return double.TryParse(
                    str,
                    System.Globalization.NumberStyles.Any,
                    null,
                    out dNullable
                );
            }
            int dNullInt;
            return int.TryParse(
                str,
                System.Globalization.NumberStyles.Any,
                null,
                out dNullInt
            );
        }

        /// <summary>
        /// 半角英数字判定
        /// </summary>
        /// <param name="val"></param>
        /// <returns>true:英数字、false:英数字以外が含まれている。</returns>
        public static bool IsAlphanumeric(string val)
        { 
            return Regex.Match(val, "^[a-zA-Z0-9]+$").Success;
        }

        #endregion

    }
}