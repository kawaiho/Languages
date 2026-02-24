using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Collections.Generic;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 案件一覧画面トランザクション
    /// </summary>
    public class L0101Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0101Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0101Model model, bool isAll = false)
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
            foreach (DataRow row in model.Result.Table.Rows)
                row["ROWNUM"] = rownum++;
            switch (model.Query.DISPLAY_AMT)
            {
                case SystemConst.DISPLAY_AMT.PLAN_AMT:
                    model.Result.DISPLAY_SUM.Title = "計画金額総合計";
                    break;
                case SystemConst.DISPLAY_AMT.APPROVED_AMT:
                    model.Result.DISPLAY_SUM.Title = "稟議決裁総合計";
                    break;
                case SystemConst.DISPLAY_AMT.ORDERED_AMT:
                    model.Result.DISPLAY_SUM.Title = "発注総合計";
                    break;
                case SystemConst.DISPLAY_AMT.CHECKED_AMT:
                    model.Result.DISPLAY_SUM.Title = "検収総合計";
                    break;
            }
            //検索結果を表示用に変換する。
            ConvertValueForView(model);
        }

        /// <summary>
        /// 事業計画ヘッダ情報のステータスを更新する
        /// </summary>
        /// <param name="selectedKeys"></param>
        /// <param name="userId"></param>
        /// <param name="curStatus"></param>
        /// <param name="newStatus"></param>
        /// <returns></returns>
        public int UpdateStatus(L0101Model model, string userId, string curStatus, string newStatus, bool isAll, bool isAdmin, string[] budgetList)
        {
            var cnt = 0;
            //更新対象の事業計画番号を取得する。
            List<string> targetKeys = new List<string>();
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0101_S02");
            StringBuilder sbWhere = new StringBuilder();
            if (!isAdmin && budgetList.Length > 0)
            {
                foreach (string budget in budgetList)
                    if (sbWhere.Length == 0)
                    {
                        sbWhere.AppendLine(" AND L201D.BUDGET IN (");
                        sbWhere.AppendLine("'" + budget + "'");
                    }
                    else
                        sbWhere.AppendLine(",'" + budget + "'");
                sbWhere.AppendLine(" ) ");
            }
            if (!isAll)
                //全件承認以外の場合、事業計画番号の条件を追加する。
                sbWhere.AppendLine(" AND L201D.BUSINESS_PLAN_NO = :BUSINESS_PLAN_NO ");
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            if (isAll)
            {
                //全件承認の場合、対象レコードを現在ステータスを条件に取得する。
                OracleParameters parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("STATUS", curStatus);
                DataTable selectTable = dao.Select(sqlText, parameters);
                if (selectTable != null)
                    foreach (DataRow row in selectTable.Rows)
                        if (!targetKeys.Contains(row["BUSINESS_PLAN_NO"].ToString()))
                            targetKeys.Add(row["BUSINESS_PLAN_NO"].ToString());
            }
            else
            {
                //対象レコードを事業計画番号と現在ステータスを条件に取得する。
                foreach (string selectedKey in model.SelectedKeys)
                {
                    OracleParameters parameters = new OracleParameters();
                    parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                    parameters.Add("STATUS", curStatus);
                    parameters.Add("BUSINESS_PLAN_NO", selectedKey);
                    DataTable selectTable = dao.Select(sqlText, parameters);
                    if (selectTable != null && selectTable.Rows.Count > 0)
                        if (!targetKeys.Contains(selectedKey))
                            //現在ステータスと同じステータスのレコードを更新対象とする。
                            targetKeys.Add(selectedKey);
                }
            }
            var trans = dao.BeginTrans();
            try
            {
                StringBuilder sbUpdateSql = null;
                switch (newStatus)
                {
                    case SystemConst.STATUS.REQUEST:
                        sbUpdateSql = ReadSqlFile("SQL_L0101_U01");
                        break;
                    case SystemConst.STATUS.DEP_APPROVED:
                        sbUpdateSql = ReadSqlFile("SQL_L0101_U02");
                        break;
                    case SystemConst.STATUS.ACC_APPROVED:
                        sbUpdateSql = ReadSqlFile("SQL_L0101_U03");
                        break;
                    case SystemConst.STATUS.MODYFING:
                        sbUpdateSql = ReadSqlFile("SQL_L0101_U04");
                        break;
                }
                sqlText = sbUpdateSql.ToString();
                //タイムスタンプが未設定の場合は現在日時を設定する。
                if (!model.Query.TimeStamp.HasValue)
                    model.Query.TimeStamp = GetSysdate();
                foreach (var key in targetKeys)
                {
                    var parameters = new OracleParameters();
                    if (newStatus == SystemConst.STATUS.MODYFING)
                    {
                        parameters.Add("new_status", newStatus);
                        parameters.Add("program_id", model.ScreenId);
                        parameters.Add("login_user1", userId);
                    }
                    else
                    {
                        parameters.Add("login_user1", userId);
                        parameters.Add("login_user2", userId);
                        parameters.Add("new_status", newStatus);
                        parameters.Add("program_id", model.ScreenId);
                        parameters.Add("login_user3", userId);
                    }
                    parameters.Add("ccn", SystemConst.CCN_DEFAULT);
                    parameters.Add("business_plan_no", key);
                    parameters.Add("lock_datetime", model.Query.TimeStampDate + model.Query.TimeStampTime);
                    cnt += dao.Execute(sqlText, parameters);
                }
                if (cnt < targetKeys.Count)
                {
                    //更新件数が対象件数より少ない場合は、排他エラーとする。
                    dao.RollbackTrans(trans);
                    return -1;
                }
                dao.CommitTrans(trans);
                return cnt;
            }
            catch (Exception)
            {
                if (dao.Conncetion.State == ConnectionState.Open)
                    dao.RollbackTrans(trans);
                throw;
            }
        }

        /// <summary>
        /// 事業計画一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <returns></returns>
        private DataTable SelectList(L0101Model.L0101Query query)
        {
            StringBuilder sqlCommand = null;
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            switch (query.DISPLAY_AMT)
            {
                case SystemConst.DISPLAY_AMT.PLAN_AMT:
                    sqlCommand = ReadSqlFile("SQL_L0101_S01");
                    break;
                case SystemConst.DISPLAY_AMT.APPROVED_AMT:
                    sqlCommand = ReadSqlFile("SQL_L0101_S03");
                    break;
                case SystemConst.DISPLAY_AMT.ORDERED_AMT:
                    sqlCommand = ReadSqlFile("SQL_L0101_S04");
                    break;
                case SystemConst.DISPLAY_AMT.CHECKED_AMT:
                    sqlCommand = ReadSqlFile("SQL_L0101_S05");
                    break;
            }
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" L201D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //履歴（期間）
            if (query.PERIOD_SPECIFIED == SystemConst.FLAG.YES)
            {
                //期間指定ありの場合、期間開始、期間終了を指定する。
                if (!string.IsNullOrWhiteSpace(query.PERIOD_FROM))
                {
                    sqlCondition.AppendLine(" AND L202D.PLAN_YM >= :period_from ");
                    oraParams.Add("period_from", query.PERIOD_FROM);
                }
                if (!string.IsNullOrWhiteSpace(query.PERIOD_TO))
                {
                    sqlCondition.AppendLine(" AND L202D.PLAN_YM <= :period_to ");
                    oraParams.Add("period_to", query.PERIOD_TO);
                }
            }
            else
            {
                //期間指定なしの場合、当年月(セッション)を指定する。
                sqlCondition.AppendLine(" AND L202D.PLAN_YM = :current_ym ");
                oraParams.Add("current_ym", query.CurrentYM);
            }
            //予算単位
            if (!string.IsNullOrWhiteSpace(query.BUDGET_UM))
            {
                //予算単位の指定ありの場合、予算単位の条件を追加する。
                sqlCondition.AppendLine(" AND L201D.BUDGET = :budget ");
                oraParams.Add("budget", query.BUDGET_UM);
            }
            if (!query.RefAuth && query.RefBudget != null && query.RefBudget.Length > 0)
            {
                //参照権限なし、参照可能予算単位ありの場合
                sqlCondition.AppendLine(" AND L201D.BUDGET IN (");
                bool isFirst = true;
                foreach (string refBudgetItem in query.RefBudget)
                    if (isFirst)
                    {
                        sqlCondition.AppendLine("'" + refBudgetItem + "'");
                        isFirst = false;
                    }
                    else
                        sqlCondition.AppendLine(",'" + refBudgetItem + "'");
                sqlCondition.AppendLine(") ");
            }
            //予算種別
            if (!string.IsNullOrWhiteSpace(query.BUDGET_TYPE))
            {
                //予算種別の指定ありの場合、予算種別の条件を追加する。
                sqlCondition.AppendLine(" AND L201D.BUDGET_TYPE = :budget_type ");
                oraParams.Add("budget_type", query.BUDGET_TYPE);
            }
            //事業計画番号
            if (!string.IsNullOrWhiteSpace(query.BUSINESS_PLAN_NO))
            {
                //事業計画番号の指定ありの場合、事業計画番号の条件を追加する。
                sqlCondition.AppendLine(" AND L201D.BUSINESS_PLAN_NO = :business_plan_no ");
                oraParams.Add("business_plan_no", query.BUSINESS_PLAN_NO);
            }
            //プロジェクトコード
            if (!string.IsNullOrWhiteSpace(query.PROJECT_CODE))
            {
                //プロジェクトコードの指定ありの場合、プロジェクトコードの条件を指定する。
                sqlCondition.AppendLine(" AND L201D.PROJECT_CODE = :project_code ");
                oraParams.Add("project_code", query.PROJECT_CODE);
            }
            //プロジェクト種別（事業計画種別）
            if (!string.IsNullOrWhiteSpace(query.PROJECT_KB))
            {
                //プロジェクト種別の指定ありの場合、プロジェクト種別の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.BUSINESS_PLAN_TYPE = :business_plan_type ");
                oraParams.Add("business_plan_type", query.PROJECT_KB);
            }
            //ステータス
            if (!string.IsNullOrWhiteSpace(query.STATUS))
            {
                //ステータスの指定ありの場合、ステータスの条件を指定する。
                sqlCondition.AppendLine(" AND L201D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            //完了フラグ
            if (!string.IsNullOrWhiteSpace(query.COMP_FLAG))
            {
                //完了フラグの指定ありの場合、完了フラグの条件を指定する。
                sqlCondition.AppendLine(" AND L201D.COMP_FLAG = :comp_flag ");
                oraParams.Add("comp_flag", query.COMP_FLAG);
            }
            //期間延長有無フラグ
            if (!string.IsNullOrWhiteSpace(query.EXTEND_FLAG))
            {
                //期間延長有無フラグの指定ありの場合、期間延長有無フラグの条件を指定する。
                sqlCondition.AppendLine(" AND L201D.EXTEND_FLAG = :extend_flag ");
                oraParams.Add("extend_flag", query.EXTEND_FLAG);
            }
            //臨時作成フラグ
            if (!string.IsNullOrWhiteSpace(query.EXTRA_FLAG))
            {
                //臨時作成フラグの指定ありの場合、臨時作成フラグの条件を指定する。
                sqlCondition.AppendLine(" AND L201D.EXTRA_FLAG = :extra_flag ");
                oraParams.Add("extra_flag", query.EXTRA_FLAG);
            }
            //投資目的大分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_L_CLASS))
            {
                //投資目的大分類の指定ありの場合、投資目的大分類の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.PURPOSE_L_CLASS = :purpose_l_class ");
                oraParams.Add("purpose_l_class", query.PURPOSE_L_CLASS);
            }
            //投資目的小分類
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_S_CLASS))
            {
                //投資目的小分類の指定ありの場合、投資目的小分類の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.PURPOSE_S_CLASS = :purpose_s_class ");
                oraParams.Add("purpose_s_class", query.PURPOSE_S_CLASS);
            }
            //投資目的その他
            if (!string.IsNullOrWhiteSpace(query.PURPOSE_OTHER))
            {
                //投資目的その他の指定ありの場合、投資目的その他の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.PURPOSE_OTHER LIKE :purpose_other ");
                string purposeOther = query.PURPOSE_OTHER + "%";
                if (query.PURPOSE_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    //部分一致の場合は、先頭にも'%'を付加する。
                    purposeOther = "%" + purposeOther;
                oraParams.Add("purpose_other", purposeOther);
            }
            //任意入力欄１
            if (!string.IsNullOrWhiteSpace(query.FREE_NOTE1))
            {
                //任意入力欄１の指定ありの場合、任意入力欄１の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.FREE_NOTE1 LIKE :free_note1 ");
                string freeNote1 = query.FREE_NOTE1 + "%";
                if (query.FREE_NOTE1_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    //部分一致の場合は、先頭にも'%'を付加する。
                    freeNote1 = "%" + freeNote1;
                oraParams.Add("free_note1", freeNote1);
            }
            //任意入力欄２
            if (!string.IsNullOrWhiteSpace(query.FREE_NOTE2))
            {
                //任意入力欄２の指定ありの場合、任意入力欄２の条件を指定する。
                sqlCondition.AppendLine(" AND L201D.FREE_NOTE2 LIKE :free_note2 ");
                string freeNote2 = query.FREE_NOTE2 + "%";
                if (query.FREE_NOTE2_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    //部分一致の場合は、先頭にも'%'を付加する。
                    freeNote2 = "%" + freeNote2;
                oraParams.Add("free_note2", freeNote2);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：事業計画番号 昇順、作成年月 降順
            sqlCommand.AppendLine(" ORDER BY L201D.BUSINESS_PLAN_NO, L202D.PLAN_YM DESC");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// 現在の期間取得
        /// </summary>
        /// <returns></returns>
        public string[] GetCurrentPeriod(string cycle = SystemConst.BP_CYCLE.QUARTER, string ym = "")
        {
            string[] result = { "", "" };
            if (!string.IsNullOrWhiteSpace(ym) && ym.Length >= 6)
            {
                int year = Convert.ToInt32(ym.Substring(0, 4));
                int month = Convert.ToInt32(ym.Substring(4, 2));
                result[0] = string.Format("{0:D4}{1:D2}", year, month);
                switch (cycle)
                {
                    case SystemConst.BP_CYCLE.QUARTER:
                        month += 2;
                        break;
                    case SystemConst.BP_CYCLE.HALF:
                        month += 5;
                        break;
                    case SystemConst.BP_CYCLE.MONTHLY:
                        month += 0;
                        break;
                }
                if (month > 12)
                    result[1] = string.Format("{0:D4}{1:D2}", year + 1, month - 12);
                else
                    result[1] = string.Format("{0:D4}{1:D2}", year, month);
            }
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0101Model model)
        {
            var result = model.Result;
            foreach (DataRow row in result.Table.Rows)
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

        #endregion

    }
}