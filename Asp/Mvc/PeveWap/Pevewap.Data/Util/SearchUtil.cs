using System;
using System.Collections.Generic;
using System.Data.Objects;
using System.Text;
using Tisviz.Core.Const;
using Tisviz.Core.Models;
using Tisviz.Core.Util;

namespace Tisvari.Web.Core.Util
{

    public class WhereIn
    {
        public bool check { get; set; }
        public string value { get; set; }
        public string key { get; set; }

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="qs"></param>
        /// <param name="value"></param>
        /// <param name="key"></param>
        public WhereIn(bool check, string value, string key) 
        {
            this.check = check;
            this.value = value;
            this.key = key;
        }
    }

    /// <summary>
    /// ユーティリティ
    /// </summary>
    public static class SearchUtil
    {
        /// <summary>
        /// 検索条件のIN句を設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <returns>Where句</returns>
        public static string GetWhereInSql(string field, params WhereIn[] whereIn)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            StringBuilder sb = new StringBuilder();

            List<string> list = new List<string>();

            foreach (WhereIn w in whereIn) 
            {
                if (w.check) 
                {
                    list.Add(w.key);
                }
            }

            if (list.Count > 0) 
            {
                StringBuilder editField = new StringBuilder();

                foreach (string s in list) 
                {
                    if (!string.IsNullOrEmpty(editField.ToString())) 
                    {
                        editField.Append(" ,");
                    }

                    editField.Append("@" + s);
                }

                sb.Append(" ")
                  .Append(field)
                  .Append(" IN {")
                  .Append(editField)
                  .Append("}");
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return sb.ToString();
        }

        /// <summary>
        /// 検索IN句パラメータを設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <param name="prm">検索パラメータ/param>
        /// <returns>Where句</returns>
        public static void SetWhereInParm(List<ObjectParameter> prm, params WhereIn[] whereIn)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            foreach (WhereIn w in whereIn)
            {
                if (w.check)
                {
                    prm.Add(new ObjectParameter(w.key, w.value));
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }

        /// <summary>
        /// 検索条件を設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <returns>Where句</returns>
        public static string GetWhereSql(QueryString<string> qs, string field)
        {
            LogUtil.WriteStartMethod();     //メソッド開始
            LogUtil.WriteEndMethod();       //メソッド終了

            return GetWhereSql(qs.Type, field, qs.From);
        }

        /// <summary>
        /// 検索条件を設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <param name="from">From文字列/param>
        /// <returns>Where句</returns>
        public static string GetWhereSql(QueryType qs, string field, string from)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int pos = field.LastIndexOf('.');
            string editField = field.Substring(pos + 1);
            StringBuilder sb = new StringBuilder();
            switch (qs)
            {
                case QueryType.Equal:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append("=@").Append(editField);
                    }
                    break;
                case QueryType.NotEqual:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append("<>@").Append(editField);
                    }
                    break;
                case QueryType.Greater:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append(">@").Append(editField);
                    }
                    break;
                case QueryType.EqualOrGreater:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append(">=@").Append(editField);
                    }
                    break;
                case QueryType.Lesser:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append("<@").Append(editField);
                    }
                    break;
                case QueryType.EqualOrLesser:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append("<=@").Append(editField);
                    }
                    break;
                case QueryType.FromTo:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append(">=@").Append(editField).Append("From");
                        sb.Append(" AND");
                        sb.Append(" ").Append(field).Append("<=@").Append(editField).Append("To");
                    }
                    break;
                case QueryType.PartialMatch:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append(" like '%' + @").Append(editField).Append(" + '%'");
                    }
                    break;
                case QueryType.StartsWith:
                    if (!string.IsNullOrEmpty(from))
                    {
                        sb.Append(" ").Append(field).Append(" like @").Append(editField).Append(" + '%'");
                    }
                    break;
            }

            LogUtil.WriteEndMethod();       //メソッド終了
            
            return sb.ToString();
        }

        /// <summary>
        /// 検索条件を設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <returns>Where句</returns>
        public static string GetWhereSqlDate(QueryString<string> qs, string field)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int pos = field.LastIndexOf('.');
            string editField = field.Substring(pos + 1);
            StringBuilder sb = new StringBuilder();
            switch (qs.Type)
            {

                case QueryType.NotEqual:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append("<>@").Append(editField);
                    }
                    break;
                case QueryType.Greater:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append(">@").Append(editField);
                    }
                    break;
                case QueryType.EqualOrGreater:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append(">=@").Append(editField);
                    }
                    break;
                case QueryType.Lesser:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append("<@").Append(editField);
                    }
                    break;
                case QueryType.EqualOrLesser:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append("<=@").Append(editField);
                    }
                    break;
                case QueryType.FromTo:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append(">@").Append(editField).Append("From");
                        sb.Append(" AND");
                        sb.Append(" ").Append(field).Append("<@").Append(editField).Append("To");
                    }
                    break;
                default:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        sb.Append(" ").Append(field).Append("=@").Append(editField);
                    }
                    break;

            }

            LogUtil.WriteEndMethod();       //メソッド終了
            
            return sb.ToString();
        }
        /// <summary>
        /// 検索パラメータを設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <param name="prm">検索パラメータ/param>
        /// <returns>Where句</returns>
        public static void SetWhereParm(QueryString<string> qs, string field, List<ObjectParameter> prm)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            SetWhereParm(qs.Type, field, qs.From, qs.To, prm);

            LogUtil.WriteEndMethod();       //メソッド終了
        }

        /// <summary>
        /// 検索パラメータを設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド/param>
        /// <param name="from">From文字列/param>
        /// <param name="to">To文字列/param>
        /// <param name="prm">検索パラメータ/param>
        /// <returns>Where句</returns>
        public static void SetWhereParm(QueryType qs, string field, string from, string to, List<ObjectParameter> prm)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int pos = field.LastIndexOf('.');
            string editField = field.Substring(pos + 1);
            switch (qs)
            {
                case QueryType.FromTo:
                    if (!string.IsNullOrEmpty(from) && !string.IsNullOrEmpty(to))
                    {
                        prm.Add(new ObjectParameter(editField + "From", from));
                        prm.Add(new ObjectParameter(editField + "To", to));
                    }
                    break;
                case QueryType.PartialMatch:
                    if (!string.IsNullOrEmpty(from))
                    {
                        prm.Add(new ObjectParameter(editField, System.Text.RegularExpressions.Regex.Replace(from, "([%_\\*\\]\\[])", "[$1]")));
                    }
                    break;
                case QueryType.StartsWith:
                    if (!string.IsNullOrEmpty(from))
                    {
                        prm.Add(new ObjectParameter(editField, System.Text.RegularExpressions.Regex.Replace(from, "([%_\\*\\]\\[])", "[$1]")));
                    }
                    break;
                default:
                    if (!string.IsNullOrEmpty(from))
                    {
                        prm.Add(new ObjectParameter(editField, from));
                    }
                    break;
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }
        /// <summary>
        /// 検索パラメータを設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド</param>
        /// <param name="prm">検索パラメータ</param>
        /// <returns>Where句</returns>
        public static void SetWhereParmDecimal(QueryString<string> qs, string field, List<ObjectParameter> prm)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int pos = field.LastIndexOf('.');
            string editField = field.Substring(pos + 1);
            switch (qs.Type)
            {
                case QueryType.FromTo:
                    if (!string.IsNullOrEmpty(qs.From) && !string.IsNullOrEmpty(qs.To))
                    {
                        prm.Add(new ObjectParameter(editField + "From", decimal.Parse(qs.From)));
                        prm.Add(new ObjectParameter(editField + "To", decimal.Parse(qs.To)));
                    }
                    break;
                default:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        prm.Add(new ObjectParameter(editField, decimal.Parse(qs.From)));
                    }
                    break;
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }

        /// <summary>
        /// 検索パラメータを設定する
        /// </summary>
        /// <param name="qs">検索条件文字列</param>
        /// <param name="field">対象フィールド</param>
        /// <param name="prm">検索パラメータ</param>
        /// <param name="langCd">言語</param>
        /// <returns>Where句</returns>
        public static void SetWhereParmDate(QueryString<string> qs, string field, List<ObjectParameter> prm, string langCd)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int pos = field.LastIndexOf('.');
            string editField = field.Substring(pos + 1);
            switch (qs.Type)
            {
                case QueryType.FromTo:
                    if (!string.IsNullOrEmpty(qs.From) && !string.IsNullOrEmpty(qs.To))
                    {
                        prm.Add(new ObjectParameter(editField + "From", DateUtil.GetDate(qs.From, langCd)));
                        prm.Add(new ObjectParameter(editField + "To", DateUtil.GetDate(qs.To, langCd)));
                    }
                    break;
                default:
                    if (!string.IsNullOrEmpty(qs.From))
                    {
                        prm.Add(new ObjectParameter(editField, DateUtil.GetDate(qs.From, langCd)));
                    }
                    break;
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }

    }

}
