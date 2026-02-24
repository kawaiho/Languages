using ClosedXML.Excel;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;
using System.Web;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// Excelに関連したユーティリティ
    /// </summary>
    public class ExcelUtil
    {

        #region メソッド

        /// <summary>
        /// 画面のグリッドデータよりEXCELファイル（バイト配列）を作成します
        /// </summary>
        /// <param name="result"></param>
        /// <param name="title"></param>
        /// <returns></returns>
        public static byte[] CreateSimpleReport(GridModel result, string title)
        {
            const int ROWNUM_COLUMN = 2;
            const int ROWNUM_DATA = 3;
            const int COLNUM_DATA = 2;
            string tmpFile = HttpContext.Current.Server.MapPath(string.Format("~/temp/{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssfff")));
            // ワークブックを作成
            XLWorkbook xlsWorkbook = new XLWorkbook();
            // ワークシートを作成し、シートを取得
            IXLWorksheet sheet = xlsWorkbook.AddWorksheet("EXCEL出力");
            try
            {
                // グリッドの表示カラムのみ出力する
                var columns = new List<ResultColumn>();
                //----------------------------------------------------------------------
                foreach (var clm in result.GetColumnList(true).Where(c => c.Visible))
                    columns.Add(clm);

                //１．シート
                sheet.Style.Font.SetFontName("ＭＳ Ｐゴシック");
                sheet.Style.Font.SetFontSize(11);

                //２．列
                //項目名、幅、配置場所の出力
                {
                    int col = COLNUM_DATA;
                    foreach (var clm in columns)
                    {
                        // 列タイトルの設定
                        sheet.Cell(ROWNUM_COLUMN, col).Value = clm.Title;
                        // 横位置
                        switch (clm.Align)
                        {
                            case ResultColumn.ALIGN.CENTER:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                                break;
                            case ResultColumn.ALIGN.LEFT:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Left;
                                break;
                            case ResultColumn.ALIGN.RIGHT:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                                break;
                        }
                        // フォーマット
                        switch (clm.Type)
                        {
                            case ResultColumn.TYPE.CURRENCY:
                                sheet.Column(col).Style.NumberFormat.SetFormat("#,##0");
                                break;
                            default:
                                sheet.Column(col).Style.NumberFormat.SetFormat("@");
                                break;
                        }
                        col++;
                    }
                }

                //３．タイトル行
                //　1セルに結合
                sheet.Row(1).Height = 20;
                var titleRng = sheet.Range("B1");
                sheet.Range(1, COLNUM_DATA, 1, columns.Count + COLNUM_DATA - 1).Merge();
                titleRng.Value = title;
                titleRng.Style.Fill.BackgroundColor = XLColor.Green;
                titleRng.Style.Font.Bold = true;
                titleRng.Style.Font.FontSize = 11;
                titleRng.Style.Font.FontColor = XLColor.White;
                titleRng.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;

                //４．列タイトル行
                sheet.Row(ROWNUM_COLUMN).Height = 23;
                var colTtlRng = sheet.Range(ROWNUM_DATA - 1, COLNUM_DATA, ROWNUM_DATA - 1, columns.Count + COLNUM_DATA - 1);
                colTtlRng.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                colTtlRng.Style.Fill.BackgroundColor = XLColor.LightGreen;
                colTtlRng.Style.NumberFormat.SetFormat("@");

                //５．全体
                var rng = sheet.Range(1, COLNUM_DATA, result.Table.Rows.Count + ROWNUM_DATA - 1, columns.Count + COLNUM_DATA - 1);

                // 罫線を引く
                rng.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                rng.Style.Border.InsideBorder = XLBorderStyleValues.Thin;

                //データの出力
                {
                    int row = ROWNUM_DATA;
                    foreach (DataRow dtrow in result.Table.Rows)
                    {
                        int col = COLNUM_DATA;
                        foreach (var clm in columns)
                        {
                            sheet.Cell(row, col).Value = dtrow[clm.Name].ToString();
                            col++;
                        }
                        row++;
                    }
                }

                // ワークシート中の全ての列幅を自動調整
                sheet.Columns().AdjustToContents();
                xlsWorkbook.SaveAs(tmpFile);
            }
            catch (Exception)
            {
                throw;
            }
            finally
            {
                if (xlsWorkbook != null) xlsWorkbook.Dispose();
            }
            byte[] bs = null;
            // ファイルを開く
            using (var fs = new FileStream(tmpFile, FileMode.Open, FileAccess.Read))
            {
                // ファイルを読み込むバイト型配列を作成する
                bs = new byte[fs.Length];
                // ファイルの内容をすべて読み込む
                fs.Read(bs, 0, bs.Length);
            }
            try
            {
                File.Delete(tmpFile);
            }
            catch (Exception)
            {
                //何もしない
            }
            return bs;
        }

        /// <summary>
        /// 画面のグリッドデータよりEXCELファイル（バイト配列）を作成します
        /// </summary>
        /// <param name="result"></param>
        /// <param name="isErrorExcel"></param>
        /// <returns></returns>
        public static byte[] CreateCustomizedExcel(GridModel result, bool isErrorExcel)
        {
            const int ROWNUM_COLUMN = 1;
            const int ROWNUM_DATA = 2;
            const int COLNUM_DATA = 1;
            const string ERR_COLUMN = "ERR_INFO";
            string tmpFile = HttpContext.Current.Server.MapPath(string.Format("~/temp/{0}.xlsx", DateTime.Now.ToString("yyyyMMddHHmmssfff")));
            // ワークブックを作成
            XLWorkbook xlsWorkbook = new XLWorkbook();
            // ワークシートを作成し、シートを取得
            IXLWorksheet sheet = xlsWorkbook.AddWorksheet("EXCEL出力");
            try
            {
                // グリッドの表示カラムのみ出力する
                var columns = new List<ResultColumn>();
                //----------------------------------------------------------------------
                foreach (var clm in result.GetColumnList(true))
                    if (clm.Visible)
                        columns.Add(clm);
                    else if (isErrorExcel && clm.Name == ERR_COLUMN)
                        columns.Add(clm);

                //１．シート
                sheet.Style.Font.SetFontName("ＭＳ Ｐゴシック");
                sheet.Style.Font.SetFontSize(11);

                //２．列
                //項目名、幅、配置場所の出力
                {
                    int col = COLNUM_DATA;
                    foreach (var clm in columns)
                    {
                        // 横位置
                        switch (clm.Align)
                        {
                            case ResultColumn.ALIGN.CENTER:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                                break;
                            case ResultColumn.ALIGN.LEFT:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Left;
                                break;
                            case ResultColumn.ALIGN.RIGHT:
                                sheet.Column(col).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                                break;
                        }
                        // フォーマット
                        switch (clm.Type)
                        {
                            case ResultColumn.TYPE.CURRENCY:
                                sheet.Column(col).Style.NumberFormat.SetFormat("#,##0");
                                break;
                            default:
                                sheet.Column(col).Style.NumberFormat.SetFormat("@");
                                break;
                        }
                        // 列タイトルの設定
                        sheet.Cell(ROWNUM_COLUMN, col).Value = clm.Title;
                        col++;
                    }
                }

                //４．列タイトル行
                sheet.Row(ROWNUM_COLUMN).Height = 23;
                var colTtlRng = sheet.Range(ROWNUM_DATA - 1, COLNUM_DATA, ROWNUM_DATA - 1, columns.Count + COLNUM_DATA - 1);
                colTtlRng.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                colTtlRng.Style.Fill.BackgroundColor = XLColor.LightGreen;
                colTtlRng.Style.NumberFormat.SetFormat("@");

                //５．データセル
                if (result.Table.Rows.Count > 0)
                {
                    var dataRng = sheet.Range(ROWNUM_DATA, COLNUM_DATA, result.Table.Rows.Count + 1, columns.Count + COLNUM_DATA - 1);
                    int col = COLNUM_DATA;
                    foreach (var clm in columns)
                    {
                        dataRng = sheet.Range(ROWNUM_DATA, col, result.Table.Rows.Count + 1, col);
                        if (clm.Name == ERR_COLUMN)
                            dataRng.Style.Fill.BackgroundColor = XLColor.Yellow;
                        else if (!clm.CanEditForExcel)
                            dataRng.Style.Fill.BackgroundColor = XLColor.DarkGray;
                        col++;
                    }
                }

                //６．全体
                var rng = sheet.Range(1, COLNUM_DATA, result.Table.Rows.Count + ROWNUM_DATA - 1, columns.Count + COLNUM_DATA - 1);
                // 罫線を引く
                rng.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
                rng.Style.Border.InsideBorder = XLBorderStyleValues.Thin;
                //データの出力
                {
                    int row = ROWNUM_DATA;
                    foreach (DataRow dtrow in result.Table.Rows)
                    {
                        int col = COLNUM_DATA;
                        foreach (var clm in columns)
                        {
                            sheet.Cell(row, col).Value = dtrow[clm.Name].ToString();
                            col++;
                        }
                        row++;
                    }
                }
                // ワークシート中の全ての列幅を自動調整
                sheet.Columns().AdjustToContents();
                xlsWorkbook.SaveAs(tmpFile);
            }
            catch (Exception)
            {
                throw;
            }
            finally
            {
                if (xlsWorkbook != null)
                    xlsWorkbook.Dispose();
            }

            byte[] bs = null;
            // ファイルを開く
            using (var fs = new FileStream(tmpFile, FileMode.Open, FileAccess.Read))
            {
                // ファイルを読み込むバイト型配列を作成する
                bs = new byte[fs.Length];
                // ファイルの内容をすべて読み込む
                fs.Read(bs, 0, bs.Length);
            }
            try
            {
                File.Delete(tmpFile);
            }
            catch (Exception)
            {
                //何もしない
            }
            return bs;
        }

        #endregion

    }
}
