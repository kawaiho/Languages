using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// オーダー状況一覧画面トランザクション
    /// </summary>
    public class L0301Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0301Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0301Model model, bool isAll = false)
        {
            DataTable selectResult = this.SelectList(model.Query);
            //合計件数を設定
            if (selectResult == null)
                model.Query.TotalCount = 0;
            else
                model.Query.TotalCount = selectResult.Rows.Count;
            //ソートキーの設定
            string sortKey = string.Empty;
            foreach (var column in model.Result.GetColumnList())
                if (!string.IsNullOrEmpty(column.SorkKey) && column.SorkKey == model.Query.SortKey)
                {
                    sortKey = column.SorkKey;
                    column.SortIcon = model.Query.SortType;
                }
            model.Query.SortKey = sortKey;
            //現在ページを設定
            PageCalculator pageCalc = new PageCalculator(model.Query);
            model.Query.CurrentPage = pageCalc.CurrPage;
            if (isAll)
                model.Result.Table = selectResult;
            else
                //現在ページのレコードのみ取得する。
                model.Result.Table = GetCurrentPage(model.Query, selectResult);
            //ROWNUMの値を1から振り直す。
            int rownum = 1;
            foreach (DataRow row in model.Result.Table.Rows) row["ROWNUM"] = rownum++;
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// オーダ状況一覧取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0301Model.L0301Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0301_S01");
            StringBuilder sqlWhere = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            // 会社コード
            sqlWhere.Append(" WHERE ORD.CCN = :ccn ");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            // 起案予算単位
            // 画面.起案予算単位入力有
            if (!string.IsNullOrWhiteSpace(query.DRAFT_BUDGET))
            {
                sqlWhere.Append(" AND ORD.DRAFT_BUDGET = :draftBudget ");
                oraParams.Add("draftBudget", query.DRAFT_BUDGET);
            }
            // 参照権限==false 
            if (!query.RefAuth && query.RefBudget != null && query.RefBudget.Length > 0)
            {
                var refBudget = query.RefBudget.Select(c => string.Format("'{0}'", c));
                sqlWhere.Append(" AND ORD.DRAFT_BUDGET IN (");
                sqlWhere.Append(string.Join(",", refBudget.ToArray()));
                sqlWhere.Append(" ) ");
            }
            // 発注予算単位
            if (!string.IsNullOrWhiteSpace(query.CONTRACT_BUDGET))
            {
                sqlWhere.Append(" AND ORD.CONTRACT_BUDGET = :contractBudget ");
                oraParams.Add("contractBudget", query.CONTRACT_BUDGET);
            }
            // 参照権限==false 
            if (!query.RefAuth && query.RefIssueBudget != null && query.RefIssueBudget.Length > 0)
            {
                var refIssueBudget = query.RefBudget.Select(c => string.Format("'{0}'", c));
                sqlWhere.Append(" AND ORD.CONTRACT_BUDGET IN (");
                sqlWhere.Append(string.Join(",", refIssueBudget.ToArray()));
                sqlWhere.Append(" ) ");
            }
            // 事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                sqlWhere.Append(" AND ORD.BUSINESS_PLAN_NO = :businessPlanNo ");
                oraParams.Add("businessPlanNo", query.BUSINESS_PLAN_NO);
            }
            // 稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlWhere.Append(" AND ORD.APPROVAL_NO = :approvalNo ");
                oraParams.Add("approvalNo", query.APPROVAL_NO);
            }
            // 稟議枝番
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
            {
                sqlWhere.Append(" AND ORD.APPROVAL_BNO = :approvalBNo ");
                oraParams.Add("approvalBNo", query.APPROVAL_BNO);
            }
            // 検収基準
            if (!string.IsNullOrWhiteSpace(query.VCH_BASIS_FLAG))
            {
                sqlWhere.Append(" AND ORD.VCH_BASIS_FLAG = :vchBasisFlag ");
                oraParams.Add("vchBasisFlag", query.VCH_BASIS_FLAG);
            }
            //---- 検収状況
            List<Tuple<string, bool>> checkFlagList = new List<Tuple<string, bool>>();
            checkFlagList.Add(new Tuple<string, bool>("0", query.CHECKED_FLAG_NOT_ACCEPTANCE));
            checkFlagList.Add(new Tuple<string, bool>("2", query.CHECKED_FLAG_SOME_ACCEPTANCE));
            checkFlagList.Add(new Tuple<string, bool>("1", query.CHECKED_FLAG_ACCEPTANCE));
            var checkedFlagList = checkFlagList.FindAll(c => c.Item2).Select(c => string.Format(" ORD.CHECKED_FLAG = '{0}' ", c.Item1));
            if (checkedFlagList.Count() > 0)
            {
                sqlWhere.Append(" AND (");
                sqlWhere.Append(string.Join(" OR ", checkedFlagList));
                sqlWhere.Append(" ) ");
            }
            //---- 検収月
            if (!string.IsNullOrWhiteSpace(query.CHECKED_DATE_FROM))
            {
                sqlWhere.Append(" AND (");
                sqlWhere.Append("      (NVL(ORD.VCH_BASIS_FLAG, ' ') = ' '  AND TO_CHAR(ORD.REC_DATE,'YYYY/MM')     >= :checkedDateFrom)");
                sqlWhere.Append("      OR");
                sqlWhere.Append("      (NVL(ORD.VCH_BASIS_FLAG, ' ') <> ' ' AND TO_CHAR(ORD.CHECKED_DATE,'YYYY/MM') >= :checkedDateFrom)");
                sqlWhere.Append("     )");
                oraParams.Add("checkedDateFrom", query.CHECKED_DATE_FROM);
            }
            //---- 検収月
            if (!string.IsNullOrWhiteSpace(query.CHECKED_DATE_TO))
            {
                sqlWhere.Append(" AND (");
                sqlWhere.Append("      (NVL(ORD.VCH_BASIS_FLAG, ' ') = ' '  AND TO_CHAR(ORD.REC_DATE,'YYYY/MM')     <= :checkedDateTo)");
                sqlWhere.Append("      OR");
                sqlWhere.Append("      (NVL(ORD.VCH_BASIS_FLAG, ' ') <> ' ' AND TO_CHAR(ORD.CHECKED_DATE,'YYYY/MM') <= :checkedDateTo)");
                sqlWhere.Append("     )");
                oraParams.Add("checkedDateTo", query.CHECKED_DATE_TO);
            }
            //---- 振分状況
            List<Tuple<string, bool>> dividedStatusList = new List<Tuple<string, bool>>();
            dividedStatusList.Add(new Tuple<string, bool>("0", query.DIVIDED_STATUS_UNDIVIDED));
            dividedStatusList.Add(new Tuple<string, bool>("2", query.DIVIDED_STATUS_SOME_DIVIDED));
            dividedStatusList.Add(new Tuple<string, bool>("1", query.DIVIDED_STATUS_DIVIDED));
            var checkedDividedStatusList = dividedStatusList.FindAll(c => c.Item2).Select(c => string.Format(" ORD.DIVIDED_STATUS = '{0}' ", c.Item1));
            if (checkedDividedStatusList.Count() > 0)
            {
                sqlWhere.Append(" AND (");
                sqlWhere.Append(string.Join(" OR ", checkedDividedStatusList));
                sqlWhere.Append(" ) ");
            }
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString());
            return dao.Select(sqlText, oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0301Model model)
        {
            var result = model.Result;
            bool isExistsAttachedFilePath = System.IO.Directory.Exists(model.Query.AttachedFilePath);
            if (!isExistsAttachedFilePath)
                LogUtil.Debug("見積添付ファイルパスが見つかりません。[" + model.Query.AttachedFilePath + "]");
            foreach (DataRow row in result.Table.Rows)
            {
                if (isExistsAttachedFilePath && !string.IsNullOrWhiteSpace(row["L302_RQT_FILE"].ToString()) && !string.IsNullOrWhiteSpace(row["L302_VENDOR"].ToString()))
                {
                    // 見積添付ファイルパスを作成（見積添付ファイル保存先ルートパス \ 仕入先コード( + [任意]仕入先名) + \ 見積添付ファイル名）
                    string[] dirs = System.IO.Directory.GetDirectories(model.Query.AttachedFilePath, row["L302_VENDOR"].ToString() + "*");
                    if (dirs.Count() > 0)
                    {
                        string dir = Path.GetFileName(dirs.First());
                        string attachedDir = Path.Combine(model.Query.AttachedFilePath, dir);
                        string[] files = System.IO.Directory.GetFiles(attachedDir, "*" + row["L302_RQT_FILE"].ToString());
                        if (files.Count() > 0)
                        {
                            string file = Path.GetFileName(files.First());
                            row["RQT_FILE_OPEN"] = Path.Combine(dir, file);
                            string attachedFilePath = Path.Combine(model.Query.AttachedFilePath, row["RQT_FILE_OPEN"].ToString());
                            bool isExists = System.IO.File.Exists(attachedFilePath);
                            LogUtil.Debug("attachedFilePath : [" + attachedFilePath + "] isExists: " + isExists.ToString());
                            // 見積添付ファイルが存在する場合、「"1"」、存在しない場合、「"0"」
                            row["DISABLED"] = isExists ? "1" : "0";
                        }
                        else
                            row["DISABLED"] = "0";
                    }
                    else
                        row["DISABLED"] = "0";
                    if ("0".Equals(row["DISABLED"]))
                        row["L302_RQT_FILE"] = string.Empty;
                }
                foreach (var clm in result.GetColumnList())
                {
                    var name = clm.Name;
                    string columnType = clm.Type;
                    switch (columnType)
                    {
                        case ResultColumn.TYPE.CURRENCY:
                            //列タイプ：金額の場合は右寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.RIGHT;
                            break;
                        case ResultColumn.TYPE.YEAR_MONTH:
                            //列タイプ：年月の場合は中央寄せで表示する。
                            clm.Align = ResultColumn.ALIGN.CENTER;
                            break;
                    }
                }
            }
        }

        #endregion

    }
}