#region Imports

using System;
using System.Collections.Generic;
using System.Configuration;
using System.Reflection;
using System.Web.Mvc;
using System.Globalization;
using Tisviz.Core.Const;
using Tisviz.Core.Models;
using Tisviz.Data.Models;

#endregion

namespace Tisviz.Core.Util
{
    /// <summary>
    /// ユーティリティ
    /// </summary>
    public static class ViewUtil
    {

        /// <summary>
        /// ラベルを取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="key">ラベルキー</param>
        /// <returns>ラベル</returns>
        public static string GetScrLabel(ViewDataDictionary ViewData, string key)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // ラベル
            IDictionary<string, string> _scr = (IDictionary<string, string>)ViewData[SystemConst.SCR_LABEL];

            if (_scr != null && _scr.ContainsKey("SCR-" + key))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return _scr["SCR-" + key];
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return string.Empty;
        }

        /// <summary>
        /// MessageModelsを取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="key">メッセージキー</param>
        /// <returns>MessageModels</returns>
        public static MessageModels GetMsgModel(ViewDataDictionary ViewData, string key)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // メッセージ
            IDictionary<string, MessageModels> _msg =
                            (IDictionary<string, MessageModels>)ViewData[SystemConst.SCR_MSG];

            if (_msg.ContainsKey(key))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return _msg[key];
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return new MessageModels();

        }

        /// <summary>
        /// StatusColorsを取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="buriCd">分類CD</param>
        /// <param name="value">ステータス値</param>
        /// <returns>StatusColors</returns>
        public static StatusColors getStatusColors(ViewDataDictionary ViewData, string buriCd, string value)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            IDictionary<string, IDictionary<string, StatusColors>> scrStatus = (IDictionary<string, IDictionary<string, StatusColors>>)ViewData[SystemConst.SCR_STATUS];
            
            StatusColors color = new StatusColors();

            if (string.IsNullOrEmpty(value)) 
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return color;
            }

            if (scrStatus.ContainsKey(buriCd))
            {
                IDictionary<string, StatusColors> scrBuri = (IDictionary<string, StatusColors>)scrStatus[buriCd];

                if (scrBuri.ContainsKey(value))
                {
                    color = (StatusColors)scrBuri[value];
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return color;
        
        }

        /// <summary>
        /// コード名を取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="buriCd">分類CD</param>
        /// <param name="key">キー値</param>
        /// <returns>コード名</returns>
        public static string getCodeName(ViewDataDictionary ViewData, string buriCd, string key)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string value = string.Empty;

            IDictionary<string, IDictionary<string, string>> scrCode = (IDictionary<string, IDictionary<string, string>>)ViewData[SystemConst.SCR_CODE];

            if (!string.IsNullOrEmpty(key))
            {
                if (scrCode.ContainsKey(buriCd))
                {
                    IDictionary<string, string> text = scrCode[buriCd];

                    if (text.ContainsKey(key)) 
                    {
                        value = text[key];
                    }
                }

            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return value;

        }

        /// <summary>
        /// 項目情報を取得
        /// </summary>
        /// <returns>項目情報。（未定義の場合=true）</returns>
        public static bool getItem(Object obj, IList<ScreenItem> sItems)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            bool setFlg = false;

            foreach (PropertyInfo property in obj.GetType().GetProperties())
            {
                // デフォルトはON
                property.SetValue(obj, true, null);

                bool flg = false;

                foreach (ScreenItem sItem in sItems)
                {
                    if (sItem.Item.Equals(property.Name))
                    {
                        property.SetValue(obj, sItem.Check, null);

                        if (!flg) flg = true;

                        break;
                    }
                }

                if (!flg) setFlg = true;
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return setFlg;
        }

        /// <summary>
        /// 数値をカンマ区切りに変換
        /// </summary>
        /// <param name="target">変換対象数値</param>
        /// <param name="isScale">小数点の付与</param>
        /// <returns>カンマ区切り変換後数値</returns>
        /// <remarks>カンマ区切りされた数値文字列</remarks>
        public static string FormatCurrency(string target, bool isScale)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string num = target.Replace(",", "");

            bool isMinus = false;
            int result;


            if (int.TryParse(num, out result))
            {
                double parse = Double.Parse(num);
                //データがマイナス値かどうかを判断する
                if (parse < 0)
                {
                    isMinus = true;
                }
            }

            string decValue = string.Empty;

            string[] splitData = num.Split('.');

            string numValue = splitData[0];

            if (splitData.Length > 1)
            {
                decValue = splitData[1];
            }

            if (int.TryParse(numValue, out result))
            {

                //整数部を３桁区切り
                numValue = string.Format("{0:#,##0}", System.Math.Abs(long.Parse(numValue)));

                //マイナス値の場合
                if (isMinus)
                {
                    numValue = "-" + numValue;
                }

            }

            if (isScale)
            {
                if (!string.IsNullOrEmpty(decValue))
                {
                    numValue = numValue + "." + decValue;
                }
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return numValue;

        }

        /// <summary>
        /// 項目選択の情報を取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="screenID">画面ID</param>
        /// <returns>項目選択の情報</returns>
        public static IList<ScreenItem> GetScreenItem(ViewDataDictionary ViewData, string screenID)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string timestamp;

            LogUtil.WriteEndMethod();       //メソッド終了
            
            return GetScreenItem(ViewData, screenID, out timestamp);
        }

        /// <summary>
        /// 項目選択の情報を取得
        /// </summary>
        /// <param name="ViewData">ViewData</param>
        /// <param name="screenID">画面ID</param>
        /// <param name="timestamp">タイムスタンプ</param>
        /// <returns>項目選択の情報</returns>
        public static IList<ScreenItem> GetScreenItem(ViewDataDictionary ViewData, string screenID, out string timestamp)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // 画面初期設定
            IDictionary<string, ZTSKWT18> items = (IDictionary<string, ZTSKWT18>)ViewData[SystemConst.SCR_ITEM];

            if (items.ContainsKey(screenID))
            {
                ZTSKWT18 ZTSKWT18 = (ZTSKWT18)items[screenID];
                timestamp = Convert.ToBase64String(ZTSKWT18.TIMESTAMP);

                LogUtil.WriteEndMethod();       //メソッド終了
                
                return JsonConvert<ScreenItem>.JsonToModels(ZTSKWT18.CUSVAL);
            }

            timestamp = string.Empty;

            LogUtil.WriteEndMethod();       //メソッド終了
            
            return new List<ScreenItem>();
        }

        /// <summary>
        /// Boolean判定
        /// </summary>
        /// <param name="b">判定対象</param>
        /// <returns>判定値</returns>
        public static bool isBoolean(bool? b, bool nullFlg = false)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            if (b == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return nullFlg;
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return (Boolean)b;
        }

        /// <summary>
        /// String判定
        /// </summary>
        /// <param name="s">判定対象</param>
        /// <param name="g">判定値</param>
        /// <returns>判定値</returns>
        public static bool isStringBoolean(string s, string g)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            if (string.IsNullOrEmpty(s))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return false;
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return s.Equals(g);
        }

        /// <summary>
        /// アプリケーションのルート名を取得する
        /// </summary>
        /// <returns>ルート名</returns>
        public static string GetAppRootName()
        {
            LogUtil.WriteStartMethod();     //メソッド開始
            LogUtil.WriteEndMethod();       //メソッド終了

            return ConfigurationManager.AppSettings[SystemConst.KEY_APP_ROOT_NAME];
        }

        /// <summary>
        /// 日付を比較して、日数の差分を返す
        /// </summary>
        /// <param name="s">START日付</param>
        /// <param name="e">END日付</param>
        /// <returns>日数の差分</returns>
        public static string DateDiff(DateTime? s, DateTime? e)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string retValue = string.Empty;

            if (s == null || e == null) 
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return retValue;
            }

            DateTime start = (DateTime)s;
            DateTime end = (DateTime)e;

            LogUtil.WriteEndMethod();       //メソッド終了

            return DateDiff(start, end);
        }

        /// <summary>
        /// 日付を比較して、日数の差分を返す
        /// </summary>
        /// <param name="s">START日付</param>
        /// <param name="e">END日付</param>
        /// <returns>日数の差分</returns>
        public static string DateDiff(DateTime? s, DateTime e)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string retValue = string.Empty;

            if (s == null || e == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return retValue;
            }

            DateTime start = (DateTime)s;

            LogUtil.WriteEndMethod();       //メソッド終了

            return DateDiff(start, e);
        }

        /// <summary>
        /// 日付を比較して、日数の差分を返す
        /// </summary>
        /// <param name="s">START日付</param>
        /// <param name="e">END日付</param>
        /// <returns>日数の差分</returns>
        private static string DateDiff(DateTime s, DateTime e)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            string retValue = string.Empty;

            if (s == null || e == null)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return retValue;
            }

            TimeSpan span = s - e;

            retValue = Convert.ToString(span.Days);

            LogUtil.WriteEndMethod();       //メソッド終了

            return retValue;
        }

        /// <summary>
        /// サブ画面かどうか
        /// </summary>
        /// <param name="screenId">画面ID</param>
        /// <returns>サブ画面=true</returns>
        public static bool IsSubWindow(string screenId)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            if (screenId == SystemConst.SCREEN_ID_K0007 || screenId == SystemConst.SCREEN_ID_K0008 ||
                screenId == SystemConst.SCREEN_ID_K0009 || screenId == SystemConst.SCREEN_ID_K0010 ||
                screenId == SystemConst.SCREEN_ID_K0011 || screenId == SystemConst.SCREEN_ID_K0012)
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return true;
            }
            else
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return false;
            }
        }
    }
}