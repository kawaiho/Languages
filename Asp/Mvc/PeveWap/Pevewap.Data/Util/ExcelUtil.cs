using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Text;
using Microsoft.Office.Interop.Excel;
using Tisviz.Core.Models;

namespace Tisviz.Core.Util
{
    /// <summary>
    /// Excelに関連したユーティリティ
    /// </summary>
    public class ExcelUtil
    {
        /// <summary>
        /// セルの色指定を含めた設定をする
        /// </summary>
        /// <param name="range"></param>
        /// <param name="rowIndex"></param>
        /// <param name="colIndex"></param>
        /// <param name="converter"></param>
        /// <param name="status"></param>
        public static void SetStatusCell(Range range, int rowIndex, int colIndex, ColorConverter converter, StatusColors status)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            range[rowIndex, colIndex] = status.LevelName;

            if (!string.IsNullOrEmpty(status.Color))
            {
                range[rowIndex, colIndex].Interior.Color = converter.ConvertFromString(status.Color);
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }

        /// <summary>
        /// 番号をアルファベットに変換(2ケタまで)
        /// </summary>
        public static string number2alphabet(int intNumberCol)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            int intAlpha1;
            int intAlpha2;
            string number2alphabet=string.Empty;
            intAlpha1 = (intNumberCol - 1) / 26;
            intAlpha2 = intNumberCol - (intAlpha1 * 26);
            if(intAlpha1 > 0){
                number2alphabet = ((char)(intAlpha1 + 64)).ToString();
            }
            if(intAlpha2 > 0 ){
                number2alphabet = number2alphabet + ((char)(intAlpha2 + 64)).ToString();
            }
            
            LogUtil.WriteEndMethod();       //メソッド終了

            return number2alphabet;
        }

        /// <summary>
        /// 列番号整数をアルファベット文字列に変換(2ケタまで)(例：44⇒"AR:AR")
        /// </summary>
        /// <param name="num">列番号</param>
        /// <returns>アルファベット文字列</returns>
        public static string columnNumberToAlphabet(int num)
        {
            LogUtil.WriteStartMethod();     //メソッド開始
            LogUtil.WriteEndMethod();       //メソッド終了

            return ExcelUtil.number2alphabet(num) + ":" + ExcelUtil.number2alphabet(num);
        }

        /// <summary>
        /// ダウンロードオブジェクトの解放
        /// </summary>
        /// <param name="newXlsApp">アプリケーション</param>
        /// <param name="xlsWorkbook">ブック</param>
        /// <param name="sheet">シート</param>
        public static void Destroy(Application app, Workbook book, Worksheet sheet)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            if (book != null)
            {
                book.Close();
            }

            if (app != null)
            {
                app.Quit();
            }

            ExcelUtil.ReleaseObject(sheet);
            ExcelUtil.ReleaseObject(book);
            ExcelUtil.ReleaseObject(app);

            LogUtil.WriteEndMethod();       //メソッド終了
        }

        /// <summary>
        /// ダウンロードの後処理
        /// </summary>
        /// <param name="obj">オブジェクト</param>
        private static void ReleaseObject(object obj)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            try
            {
                System.Runtime.InteropServices.Marshal.ReleaseComObject(obj);
                obj = null;
            }
            catch (Exception)
            {
                obj = null;
            }
            finally
            {
                GC.Collect();
            }

            LogUtil.WriteEndMethod();       //メソッド終了
        }
    }
}
