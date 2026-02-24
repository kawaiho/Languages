using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Web.Mvc;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// ビュー　ユーティリティ
    /// </summary>
    /// <remarks>
    /// ビューファイル内で、モデルや値の各種操作を効率的に行うためのユーティリティ
    /// </remarks>
    public static partial class ViewUtil
    {

        #region メソッド

        /// <summary>
        /// 画面メインカラーを取得する
        /// </summary>
        /// <param name="viewData"></param>
        /// <returns></returns>
        public static string GetScreenColor(this ViewDataDictionary viewData)
        {
            return (string)viewData[SystemConst.VIEWDATA_KEY.HEADER_COLOR];
        }

        /// <summary>
        /// アプリケーションのルート名を取得する
        /// </summary>
        /// <returns>ルート名</returns>
        public static string GetAppRootName()
        {
            return ConfigurationManager.AppSettings[SystemConst.WEBCONFIG_KEY.APP_ROOT_NAME];
        }

        /// <summary>
        /// 画面表示時にポップアップ表示するエラーメッセージを設定する
        /// </summary>
        /// <param name="viewData"></param>
        /// <param name="error"></param>
        /// <returns></returns>
        public static void SetOnLoadMessage(this ViewDataDictionary viewData, MessageModel error)
        {
            viewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE] = error.GetDisplayMessage();
            viewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE_TYPE] = error.LEVEL;
        }

        /// <summary>
        /// 画面表示時にポップアップ表示するエラーメッセージを設定する
        /// </summary>
        /// <param name="viewData"></param>
        /// <param name="text"></param>
        /// <param name="errorlevel"></param>
        public static void SetOnLoadMessage(this ViewDataDictionary viewData, string text , string errorlevel )
        {
            viewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE] = text;
            viewData[SystemConst.VIEWDATA_KEY.ONLOAD_MESSAGE_TYPE] = errorlevel;
        }

        /// <summary>
        /// 検索画面　トップメニュー管理クラスを取得する
        /// </summary>
        /// <param name="viewData"></param>
        /// <returns></returns>
        public static TopMenuModel GetTopMenu(this ViewDataDictionary viewData)
        {
            return (TopMenuModel)viewData[SystemConst.VIEWDATA_KEY.TOP_MENU];
        }

        /// <summary>
        /// 指定のキーのコードマスタ（データ）を追加する
        /// </summary>
        /// <param name="viewData"></param>
        /// <param name="model"></param>
        public static void AddCodeMaster(this ViewDataDictionary viewData,  CodeMasterModel model)
        {
            viewData["CM_" + model.KeyName ] = model;
        }
 
        /// <summary>
        /// 指定のキーのコードマスタ（モデル）を取得する
        /// </summary>
        /// <param name="viewData"></param>
        /// <param name="key"></param>
        /// <returns></returns>
        public static CodeMasterModel GetCodeMaster(this ViewDataDictionary viewData, string key)
        {
            return (CodeMasterModel)viewData["CM_" + key];
        }

        /// <summary>
        /// 検索結果データを行データ操作用リストに変換する
        /// </summary>
        /// <param name="table"></param>
        /// <returns></returns>
        public static List<ResultViewRow> ToResultViewTList(DataTable table)
        {
            var list = new List<ResultViewRow>();
            foreach (DataRow row in table.Rows) list.Add(new ResultViewRow(row));
            return list;
        }

        /// <summary>
        /// 行データ文字列変換
        /// </summary>
        /// <param name="row"></param>
        /// <param name="name"></param>
        /// <param name="nullvalue"></param>
        /// <returns></returns>
        public static string RowToString(DataRow row, string name, string nullvalue = "NULL")
        {
            if (row.Table.Columns.Contains(name))
                return row[name].ToString();
            else
                //画面にNULLを表示
                return nullvalue;
        }

        /// <summary>
        /// 行データ文字列変換
        /// </summary>
        /// <param name="row"></param>
        /// <param name="col"></param>
        /// <param name="nullvalue"></param>
        /// <returns></returns>
        public static string RowToString(DataRow row, ResultColumn col, string nullvalue = "")
        {
            if (row.Table.Columns.Contains(col.Name))
            {
                if (row[col.Name] == null || row[col.Name].Equals(DBNull.Value))
                    return nullvalue;
                else if (col.Type == ResultColumn.TYPE.CURRENCY)
                {
                    string value = string.Empty;
                    if (DBNull.Value.Equals(row[col.Name]))
                        value = "0";
                    else
                    {
                        long result = 0;
                        if (long.TryParse(row[col.Name].ToString(), out result))
                            value = result.ToString(ResultColumn.DISPLAY_FORMAT.CURRENCY);
                        else
                            value = row[col.Name].ToString();
                    }
                    return value;
                }
                else
                    return row[col.Name].ToString();
            }
            else
                //画面にNULLを表示
                return nullvalue;
        }

        #endregion

        #region クラス

        /// <summary>
        /// ビュー　ユーティリティ　フォーマット変換
        /// </summary>
        public static class Formatter
        {

            #region メソッド

            /// <summary>
            /// 【カンマ区切りの数値】に変換する
            /// </summary>
            /// <param name="target">変換対象数値</param>
            /// <param name="isScale">小数点の付与</param>
            /// <returns>カンマ区切り変換後数値</returns>
            /// <remarks>カンマ区切りされた数値文字列</remarks>
            public static string ToCurrency(string target, bool isScale = true)
            {
                LogUtil.MethodStart();
                string num = target.Replace(",", "");
                bool isMinus = false;
                int result;
                if (int.TryParse(num, out result))
                {
                    double parse = Double.Parse(num);
                    //データがマイナス値かどうかを判断する
                    if (parse < 0) isMinus = true;
                }
                string decValue = string.Empty;
                string[] splitData = num.Split('.');
                string numValue = splitData[0];
                if (splitData.Length > 1) decValue = splitData[1];
                if (int.TryParse(numValue, out result))
                {
                    //整数部を３桁区切り
                    numValue = string.Format("{0:#,##0}", System.Math.Abs(long.Parse(numValue)));
                    //マイナス値の場合
                    if (isMinus) numValue = "-" + numValue;
                }
                if (isScale && !string.IsNullOrEmpty(decValue))
                    numValue = numValue + "." + decValue;
                LogUtil.MethodExit();
                return numValue;
            }
            
            /// <summary>
            /// 【指定フォーマットの日付】に変換する
            /// ディフォルトフォーマットは yyyy/MM/dd
            /// </summary>
            /// <param name="value"></param>
            /// <param name="format"></param>
            /// <returns></returns>
            public static string ToDate(string value, string format = "yyyy/MM/dd")
            {
                DateTime dt = new DateTime();
                DateTime.TryParse(value.ToString(), out dt);
                return dt.ToString(format);
            }

            #endregion

        }

        /// <summary>
        /// 検索結果 行データ操作クラス
        /// </summary>
        public class ResultViewRow
        {

            #region フィールド

            private DataRow row;

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            /// <param name="row"></param>
            public ResultViewRow(DataRow row)
            {
                this.row = row;
            }

            #endregion

            #region メソッド

            /// <summary>
            /// セルを取得する
            /// </summary>
            /// <param name="key"></param>
            /// <returns></returns>
            public ResultViewCell Cell(string key)
            {
                return new ResultViewCell(row, key);
            }


            /// <summary>
            /// DataRowを取得する
            /// </summary>
            /// <returns></returns>
            public DataRow GetDataRow()
            {
                return row;
            }

            #endregion

            #region クラス

            /// <summary>
            /// 検索結果作成用行データ操作クラス
            /// </summary>
            public class ResultViewCell
            {

                #region フィールド

                private readonly DataRow row;

                private readonly string key;

                #endregion

                #region プロパティ

                /// <summary>
                /// 値
                /// </summary>
                public string Value { get; set; }

                #endregion

                #region コンストラクタ

                /// <summary>
                /// コンストラクタ
                /// </summary>
                /// <param name="row"></param>
                /// <param name="key"></param>
                public ResultViewCell(DataRow row, string key)
                {
                    this.row = row;
                    this.key = key;
                    if (this.row.Table.Columns.Contains(key))
                        Value = this.row[key].ToString();
                    else
                        //画面にNULLを表示
                        Value = "NULL";
                }

                #endregion

                #region メソッド

                /// <summary>
                /// 文字列変換
                /// </summary>
                /// <returns></returns>
                public override string ToString()
                {
                    return Value;
                }

                /// <summary>
                /// 通貨文字列に変換
                /// </summary>
                /// <param name="isScale"></param>
                /// <returns></returns>
                public string ToCurrency(bool isScale = true)
                {
                    return ViewUtil.Formatter.ToCurrency(this.Value, isScale);
                }

                /// <summary>
                /// 日付文字列に変換
                /// </summary>
                /// <param name="format"></param>
                /// <returns></returns>
                public string ToDate(string format = "yyyy/MM/dd")
                {
                    return ViewUtil.Formatter.ToDate(this.Value, format);
                }

                #endregion

            }

            #endregion

        }

        #endregion

    }
}