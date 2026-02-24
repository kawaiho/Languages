NamingRulesConveter.cs

using System;
using System.Text.RegularExpressions;

namespace EntityClassCodeGenerator
{
    /// <summary>
    /// 命名規則変換クラス
    /// </summary>
    public static class NamingRulesConveter
    {
        /// <summary>
        /// コンスタントケース（大文字スネークケース）をキャメルケースに変換する
        /// </summary>
        /// <param name="text"></param>
        /// <returns></returns>
        public static string ToCamel(string text)
        {
            return Regex.Replace(
                text.ToLower(),
                @"_\w",
                match => match.Value.ToUpper().Replace("_", string.Empty));
        }

        /// <summary>
        /// コンスタントケース（大文字スネークケース）をパスカルケースに変換する
        /// </summary>
        /// <param name="text"></param>
        /// <returns></returns>
        public static string ToPascal(string text)
        {
            // いったんキャメルケースに変換
            text = ToCamel(text);

            return Regex.Replace(
                text,
                @"^\w",
                match => match.Value.ToUpper());
        }

        /// <summary>
        /// テーブル名をパスカルケースに変換する。
        /// </summary>
        /// <param name="tableName">テーブル名</param>
        /// <returns>変換後のテーブル名</returns>
        public static string ToPascalTableName(string tableName)
        {
            if (tableName.ToUpper().StartsWith("D_") ||
                tableName.ToUpper().StartsWith("M_") ||
                tableName.ToUpper().StartsWith("T_") ||
                tableName.ToUpper().StartsWith("V_"))
            {
                // 先頭が「D_」「M_」「T_」「V_」の場合は除去する
                tableName = tableName.Substring(2);
            }
            // パスカルケースに変換する
            return ToPascal(tableName);
        }
    }
}
