#region Imports

using System;
using System.Web.Mvc;
using Tisviz.Core.Const;
using Tisviz.Core.Models;
using Tisviz.Data.Models;
using Tisvari.Web.Core.Util;

#endregion

namespace Tisviz.Core.Util
{
    public class ValidateUtil
    {

        /// <summary>
        /// 半角数値チェック
        /// </summary>
        /// <param name="date">検索項目</param>
        /// <param name="itemName">検索項目ID</param>
        /// <param name="lableName">検索項目名</param>
        /// <param name="errorModels">エラーモデル</param>
        /// <param name="ViewData">ViewData</param>
        /// <returns>チェック結果</returns>
        public static bool NumChk(QueryString<string> date, string itemName, string lableName, ErrorModels errorModels, ViewDataDictionary ViewData)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool result = true;

            if (!string.IsNullOrEmpty(date.From))
            {
                if (!IsNumeric(date.From))
                {
                    // メッセージの取得
                    MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E006);

                    // エラーメッセージの設定
                    errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));

                    result = false;
                }

            }

            if (date.Type.Equals(QueryType.FromTo))
            {
                if (!string.IsNullOrEmpty(date.To))
                {
                    if (!IsNumeric(date.To))
                    {
                        // メッセージの取得
                        MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E028);

                        // エラーメッセージの設定
                        errorModels.MsgInfo.Add(itemName + ".To", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));

                        result = false;
                    }
                }

            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return result;

        }

        /// <summary>
        /// 数値を比較
        /// </summary>
        /// <param name="date">検索項目</param>
        /// <param name="itemName">検索項目ID</param>
        /// <param name="lableName">検索項目名</param>
        /// <param name="errorModels">エラーモデル</param>
        /// <param name="ViewData">ViewData</param>
        /// <returns>チェック結果</returns>
        public static bool compareNum(QueryString<string> date, string itemName, string lableName, ErrorModels errorModels, ViewDataDictionary ViewData)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool result = true;

            if (date.Type.Equals(QueryType.FromTo))
            {
                if (!string.IsNullOrEmpty(date.From) && !string.IsNullOrEmpty(date.To))
                {

                    
                    double dNullableFrom;

                    double.TryParse(
                        date.From,
                        System.Globalization.NumberStyles.Any,
                        null,
                        out dNullableFrom);


                    double dNullableTo;

                    double.TryParse(
                        date.To,
                        System.Globalization.NumberStyles.Any,
                        null,
                        out dNullableTo);

                    if (dNullableFrom > dNullableTo)
                    {
                        // メッセージの取得
                        MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E029);

                        // エラーメッセージの設定
                        errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                        errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                        result = false;
                    }
                }
                else if (!(string.IsNullOrEmpty(date.From) && string.IsNullOrEmpty(date.To)))
                {
                    // メッセージの取得
                    MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E029);

                    // エラーメッセージの設定
                    errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                    errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                    result = false;
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return result;

        }

        /// <summary>
        /// 数値判定
        /// </summary>
        /// <param name="str">検査対象文字列</param>
        /// <returns>チェック判定</returns>
        private static bool IsNumeric(string str)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // 空白の場合 処理なし
            if (string.IsNullOrEmpty(str))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return true;
            }

            double dNullable;

            LogUtil.WriteEndMethod();       //メソッド終了

            return double.TryParse(
                str,
                System.Globalization.NumberStyles.Any,
                null,
                out dNullable
            );
        }

        /// <summary>
        /// 文字列を比較
        /// </summary>
        /// <param name="date">検索項目</param>
        /// <param name="itemName">検索項目ID</param>
        /// <param name="lableName">検索項目名</param>
        /// <param name="lang">言語</param>
        /// <param name="errorModels">エラーモデル</param>
        /// <param name="ViewData">ViewData</param>
        /// <returns>チェック結果</returns>
        public static bool compareString(QueryString<string> date, string itemName, string lableName, ErrorModels errorModels, ViewDataDictionary ViewData)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool result = true;

            if (date.Type.Equals(QueryType.FromTo))
            {
                if (!string.IsNullOrEmpty(date.From) && !string.IsNullOrEmpty(date.To))
                {/*
                    if (date.From.CompareTo(date.To) > 0)
                    {
                        // メッセージの取得
                        MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E003);

                        // エラーメッセージの設定
                        errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                        errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                        result = false;
                    }*/
                }
                else if (!(string.IsNullOrEmpty(date.From) && string.IsNullOrEmpty(date.To)))
                {
                    // メッセージの取得
                    MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E027);

                    // エラーメッセージの設定
                    errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                    errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                    result = false;
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return result;

        }

        /// <summary>
        /// 日付を比較
        /// </summary>
        /// <param name="date">検索項目</param>
        /// <param name="itemName">検索項目ID</param>
        /// <param name="lableName">検索項目名</param>
        /// <param name="lang">言語</param>
        /// <param name="errorModels">エラーモデル</param>
        /// <param name="ViewData">ViewData</param>
        /// <returns>チェック結果</returns>
        public static bool compareDate(QueryString<string> date, string itemName, string lableName, string lang, ErrorModels errorModels, ViewDataDictionary ViewData)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool result = true;

            if (date.Type.Equals(QueryType.FromTo))
            {
                if (!string.IsNullOrEmpty(date.From) && !string.IsNullOrEmpty(date.To))
                {
                    if (!IsFromTo(date.From, date.To, lang))
                    {
                        // メッセージの取得
                        MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E003);

                        // エラーメッセージの設定
                        errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                        errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                        result = false;
                    }
                }
                else if (!(string.IsNullOrEmpty(date.From) && string.IsNullOrEmpty(date.To)))
                {
                    // メッセージの取得
                    MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E003);

                    // エラーメッセージの設定
                    errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));
                    errorModels.MsgInfo.Add(itemName + ".To", string.Empty);

                    result = false;
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return result;

        }

        /// <summary>
        /// 日付チェック
        /// </summary>
        /// <param name="date">検索項目</param>
        /// <param name="itemName">検索項目ID</param>
        /// <param name="lableName">検索項目名</param>
        /// <param name="lang">言語</param>
        /// <param name="errorModels">エラーモデル</param>
        /// <param name="ViewData">ViewData</param>
        /// <returns>チェック結果</returns>
        public static bool isDate(QueryString<string> date, string itemName, string lableName, string lang, ErrorModels errorModels, ViewDataDictionary ViewData)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool result = true;

            if (!string.IsNullOrEmpty(date.From))
            {
                if (!IsDate(date.From, lang))
                {
                    // メッセージの取得
                    MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E002);

                    // エラーメッセージの設定
                    errorModels.MsgInfo.Add(itemName + ".From", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));

                    result = false;
                }

            }

            if (date.Type.Equals(QueryType.FromTo))
            {
                if (!string.IsNullOrEmpty(date.To))
                {
                    if (!IsDate(date.To, lang))
                    {
                        // メッセージの取得
                        MessageModels msgModel = ViewUtil.GetMsgModel(ViewData, MessageIdConst.MSG_ID_K00_E022);

                        // エラーメッセージの設定
                        errorModels.MsgInfo.Add(itemName + ".To", string.Format(msgModel.MSG, new string[] { ViewUtil.GetScrLabel(ViewData, lableName) }));

                        result = false;
                    }
                }

            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return result;

        }

        #region　日付チェック

        /// <summary>
        /// 正しい日付かどうかチェック
        /// </summary>
        /// <param name="checkYMD">日付</param>
        /// <param name="lang">言語</param>
        /// <returns>チェック結果</returns>
        public static Boolean IsDate(string checkYMD, string lang)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // 空白の場合 処理なし
            if (string.IsNullOrEmpty(checkYMD))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return true;
            }

            if (checkYMD.Length != SystemConst.LENGT_10)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return false;
            }

            try
            {

                // 文字列をDateTime値に変換する
                DateTime dt = DateUtil.GetDate(checkYMD, lang);
                if (dt < SystemConst.DATE_SQLSERVER_MINVALUE || dt > SystemConst.DATE_SQLSERVER_MAXVALUE)
                {
                    LogUtil.WriteEndMethod();       //メソッド終了

                    return false;
                }

                LogUtil.WriteEndMethod();       //メソッド終了

                return true;
            }

            catch(FormatException)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return false;
            }
        }

        #endregion

        #region　FromToチェック
        /// <summary>
        /// FromToが正しく入力されているかチェック
        /// </summary>
        /// <param name="strFrom">From日付</param>
        /// <param name="strTo">To日付</param>
        /// <returns>チェック結果</returns>
        private static Boolean IsFromTo(string strFrom, string strTo, string lang)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // メソッドで比較
            switch (DateUtil.GetDate(strFrom, lang).CompareTo(DateUtil.GetDate(strTo, lang)))
            {
                case -1:
                    LogUtil.WriteEndMethod();       //メソッド終了
                    return true;
                case 0:
                    LogUtil.WriteEndMethod();       //メソッド終了
                    return true;
                case 1:
                    LogUtil.WriteEndMethod();       //メソッド終了
                    return false;
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return false;
        }

        #endregion

    }
}
