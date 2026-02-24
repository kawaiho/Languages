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
    public class L0402Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0402Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void Search(L0402Model model, bool isAll = false)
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
            //検索結果を表示用に変換する。
            ConvertValueForView(model);
        }

        /// <summary>
        /// 連携ファイル用データを取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <returns>検索結果</returns>
        public void FileOutSearch(L0402Model model)
        {
            DataTable selectResult = this.SelectList(model.Query, true);
            //連携出力指定を解除
            model.Query.F_FILE_OUT = false;
            //ソートキーの設定
            string sortKey = string.Empty;
            foreach (var column in model.OutResult.GetColumnList())
                if (!string.IsNullOrEmpty(column.SorkKey) && column.SorkKey == model.Query.SortKey)
                {
                    sortKey = column.SorkKey;
                    column.SortIcon = model.Query.SortType;
                }
            model.Query.SortKey = sortKey;
            //現在ページを設定
            PageCalculator pageCalc = new PageCalculator(model.Query);
            model.Query.CurrentPage = pageCalc.CurrPage;
            model.OutResult.Table = selectResult;
            //ROWNUMの値を1から振り直す。
            int rownum = 1;
            foreach (DataRow row in model.Result.Table.Rows) row["ROWNUM"] = rownum++;
            //検索結果を表示用に変換する。
            ConvertValueForView(model);
        }

        /// <summary>
        /// 固定資産管理台帳の改版データを更新登録する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <returns></returns>
        public int InsertNewRev(L0402Model model, string userId, bool isAdmin, string[] budgetList)
        {
            int iRevSize = SystemConst.ASSETS_CODE.REV_SIZE;
            //更新登録対象の固定資産番号を取得する。
            List<string> targetKeys = new List<string>();
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0402_S04");
            StringBuilder sbWhere = new StringBuilder();
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            //対象レコードを固定資産番号から取得する。
            foreach (string selectedKey in model.SelectedKeys)
            {
                //キーを分割する
                if (selectedKey.Length <= iRevSize) continue;
                model.Query.SetAssetsKey = selectedKey;
                OracleParameters parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                parameters.Add("REVISION", model.Query.SetRevision);
                DataTable selectTable = dao.Select(sqlText, parameters);
                if (selectTable != null && selectTable.Rows.Count > 0)
                {
                    //最大版数超過データがあるため処理終了
                    if (selectTable.Rows[0]["M_REVISION"].ToString() == SystemConst.ASSETS_CODE.REV_MAX || selectTable.Rows[0]["M_REVISION"].ToString().Length > SystemConst.ASSETS_CODE.REV_SIZE)
                        return -2;
                    //現在ステータスと同じステータスのレコードを更新対象とする。
                    if (!targetKeys.Contains(selectedKey))
                        targetKeys.Add(selectedKey);
                }
            }
            using (var tran = dao.BeginTrans())
                try
                {
                    sqlText = ReadSqlFile("SQL_L0402_U07").ToString();
                    var cnt = 0;
                    foreach (var key in targetKeys)
                    {
                        if (key.Length <= iRevSize) continue;
                        model.Query.SetAssetsKey = key;
                        var parameters = new OracleParameters();
                        parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                        parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                        parameters.Add("REVISION", model.Query.SetRevision);
                        parameters.Add("NEW_STATUS", SystemConst.ASSETS_STATUS.MODYFING);
                        parameters.Add("APPROVAL_NO", StringUtil.ToDbStrVal(model.Query.RE_APPROVAL_NO));
                        parameters.Add("APPROVAL_BNO", StringUtil.ToDbStrVal(model.Query.RE_APPROVAL_BNO));
                        parameters.Add("PROGRAM_ID", model.ScreenId);
                        parameters.Add("LOGIN_USER", userId);
                        cnt += dao.Execute(sqlText, parameters);
                    }
                    if (cnt < targetKeys.Count)
                    {
                        //登録件数が対象件数より少ない場合は、排他エラーとする。
                        tran.Rollback();
                        return -1;
                    }
                    //コミット
                    tran.Commit();
                    return cnt;
                }
                catch (Exception)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
        }

        /// <summary>
        /// 固定資産管理台帳の入力チェック（更新用）
        /// </summary>
        /// <param name="model"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <param name="requiredList"></param>
        /// <returns></returns>
        public string ChkUpdateDataRequired(L0402Model model, string[] curStatus, bool isAdmin, string[] budgetList, string[] requiredList, ref bool isRapayErr)
        {
            int iRevSize = SystemConst.ASSETS_CODE.REV_SIZE;
            //対象の固定資産番号を取得する。
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0402_S03");
            StringBuilder sbWhere = new StringBuilder();
            StringBuilder sbBumon = new StringBuilder();
            StringBuilder sbPBumon = new StringBuilder();
            if (!isAdmin)
            {
                if (budgetList.Length > 0)
                {
                    sbWhere.AppendLine(" AND (");
                    foreach (string budget in budgetList)
                        if (sbBumon.Length == 0)
                        {
                            sbBumon.AppendLine(" L210D.BUMON_CODE IN (");
                            sbBumon.AppendLine("'" + budget + "'");
                            sbPBumon.AppendLine(" L210D.PLAN_BUMON_CODE IN (");
                            sbPBumon.AppendLine("'" + budget + "'");
                        }
                        else
                        {
                            sbBumon.AppendLine(",'" + budget + "'");
                            sbPBumon.AppendLine(",'" + budget + "'");
                        }
                    sbBumon.AppendLine(" ) ");
                    sbPBumon.AppendLine(" ) ");
                    //管理部門コードと計画部門コードの条件を連結
                    sbWhere.AppendLine(sbBumon.ToString());
                    sbWhere.AppendLine(" OR ");
                    sbWhere.AppendLine(sbPBumon.ToString());
                    sbWhere.AppendLine(" ) ");
                }
                else
                    //予算単位設定がない場合、処理不可
                    sbWhere.AppendLine(" AND 1 = 0 ");
            }
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            //対象レコードを取得する。
            foreach (string selectedKey in model.SelectedKeys)
            {
                //キー分割
                if (selectedKey.Length <= iRevSize) { continue; }
                model.Query.SetAssetsKey = selectedKey;
                OracleParameters parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                parameters.Add("REVISION", model.Query.SetRevision);
                string allStatus = string.Empty;
                for (int i = 0; i < curStatus.Length; i++)
                {
                    if (i > 0) allStatus = allStatus + ",";
                    allStatus = allStatus + curStatus[i];
                }
                parameters.Add("STATUS", allStatus);
                DataTable selectTable = dao.Select(sqlText, parameters);
                if (selectTable != null && selectTable.Rows.Count > 0)
                {
                    //必須項目の対象カラムにデータが登録されているかチェックする
                    foreach (string sCol in requiredList)
                        //未登録の場合キーを返却
                        if (selectTable.Rows[0][sCol].ToString().Trim() == string.Empty)
                            return selectedKey;
                    // 償却開始日のエラー（当月以降の日付が可能、第3営業日までは前月も可能）
                    if (selectTable.Rows[0]["REPAY_DATE_OK"].ToString().Trim() == "0")
                    {
                        isRapayErr = true;
                        return selectedKey;
                    }
                }
            }
            //チェック済
            return string.Empty;
        }

        /// <summary>
        /// 振分金額が検収金額を超えていないかチェックする
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <returns></returns>
        public string ChkDividedAmt(L0402Model model, string userId, bool isAdmin, string[] budgetList)
        {
            string ans = string.Empty;
            //更新登録対象の固定資産番号を取得する。
            List<string> targetKeys = new List<string>();
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0402_S05");
            StringBuilder sbWhere = new StringBuilder();
            StringBuilder sbBumon = new StringBuilder();
            StringBuilder sbPBumon = new StringBuilder();
            if (!isAdmin)
            {
                if (budgetList.Length > 0)
                {
                    sbWhere.AppendLine(" AND (");
                    foreach (string budget in budgetList)
                        if (sbBumon.Length == 0)
                        {
                            sbBumon.AppendLine(" C_L210D.BUMON_CODE IN (");
                            sbBumon.AppendLine("'" + budget + "'");
                            sbPBumon.AppendLine(" C_L210D.PLAN_BUMON_CODE IN (");
                            sbPBumon.AppendLine("'" + budget + "'");
                        }
                        else
                        {
                            sbBumon.AppendLine(",'" + budget + "'");
                            sbPBumon.AppendLine(",'" + budget + "'");
                        }
                    sbBumon.AppendLine(" ) ");
                    sbPBumon.AppendLine(" ) ");
                    //管理部門コードと計画部門コードの条件を連結
                    sbWhere.AppendLine(sbBumon.ToString());
                    sbWhere.AppendLine(" OR ");
                    sbWhere.AppendLine(sbPBumon.ToString());
                    sbWhere.AppendLine(" ) ");
                }
                else
                    //予算単位設定がない場合、処理不可
                    sbWhere.AppendLine(" AND 1 = 0 ");
            }
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            //対象レコードを固定資産番号から取得する。
            foreach (string selectedKey in model.SelectedKeys)
            {
                //キーを分割する
                model.Query.SetAssetsKey = selectedKey;
                OracleParameters parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                parameters.Add("REVISION", model.Query.SetRevision);
                parameters.Add("STATUS", "01");
                DataTable selectTable = dao.Select(sqlText, parameters);
                // 検収金額を超える振分金額を含む固定資産
                if (selectTable != null && selectTable.Rows.Count > 0)
                    return selectedKey + selectTable.Rows[0]["ORDER_NUM"].ToString();
            }
            return ans;
        }

        /// <summary>
        /// 固定資産管理台帳のステータスを更新する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="curStatus"></param>
        /// <param name="newStatus"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <returns></returns>
        public int UpdateStatus(L0402Model model, string userId, string curStatus, string newStatus, bool isAdmin, string[] budgetList)
        {
            string[] arrCurStatus = new string[] { curStatus };
            return UpdateStatusMain(model, userId, arrCurStatus, newStatus, isAdmin, budgetList);
        }

        /// <summary>
        /// 固定資産管理台帳のステータスを更新する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="curStatus">現在ステータス配列（複数）</param>
        /// <param name="newStatus"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <returns></returns>
        public int UpdateStatus(L0402Model model, string userId, string[] curStatus, string newStatus, bool isAdmin, string[] budgetList)
        {
            return UpdateStatusMain(model, userId, curStatus, newStatus, isAdmin, budgetList);
        }

        /// <summary>
        /// 固定資産管理台帳のステータスを更新する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="curStatus"></param>
        /// <param name="newStatus"></param>
        /// <param name="isAdmin"></param>
        /// <param name="budgetList"></param>
        /// <returns></returns>
        private int UpdateStatusMain(L0402Model model, string userId, string[] curStatus, string newStatus, bool isAdmin, string[] budgetList)
        {
            //更新対象の固定資産番号を取得する。
            List<string> targetKeys = new List<string>();
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0402_S03");
            StringBuilder sbWhere = new StringBuilder();
            StringBuilder sbBumon = new StringBuilder();
            StringBuilder sbPBumon = new StringBuilder();
            if (!isAdmin)
            {
                if (budgetList.Length > 0)
                {
                    sbWhere.AppendLine(" AND (");
                    foreach (string budget in budgetList)
                        if (sbBumon.Length == 0)
                        {
                            sbBumon.AppendLine(" L210D.BUMON_CODE IN (");
                            sbBumon.AppendLine("'" + budget + "'");
                            sbPBumon.AppendLine(" L210D.PLAN_BUMON_CODE IN (");
                            sbPBumon.AppendLine("'" + budget + "'");
                        }
                        else
                        {
                            sbBumon.AppendLine(",'" + budget + "'");
                            sbPBumon.AppendLine(",'" + budget + "'");
                        }
                    sbBumon.AppendLine(" ) ");
                    sbPBumon.AppendLine(" ) ");
                    //管理部門コードと計画部門コードの条件を連結
                    sbWhere.AppendLine(sbBumon.ToString());
                    sbWhere.AppendLine(" OR ");
                    sbWhere.AppendLine(sbPBumon.ToString());
                    sbWhere.AppendLine(" ) ");
                }
                else
                    //予算単位設定がない場合、処理不可
                    sbWhere.AppendLine(" AND 1 = 0 ");
            }
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            //対象レコードを固定資産番号と現在ステータスを条件に取得する。
            int iRevSize = SystemConst.ASSETS_CODE.REV_SIZE;
            foreach (string curSt in curStatus)
                foreach (string selectedKey in model.SelectedKeys)
                {
                    //キーを分割する
                    if (selectedKey.Length <= iRevSize) { continue; }
                    model.Query.SetAssetsKey = selectedKey;

                    OracleParameters parameters = new OracleParameters();
                    parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                    parameters.Add("STATUS", curSt);
                    parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                    parameters.Add("REVISION", model.Query.SetRevision);
                    DataTable selectTable = dao.Select(sqlText, parameters);
                    if (selectTable != null && selectTable.Rows.Count > 0 && !targetKeys.Contains(selectedKey))
                        //現在ステータスと同じステータスのレコードを更新対象とする。
                        targetKeys.Add(selectedKey);
                }
            using (var tran = dao.BeginTrans())
                try
                {
                    StringBuilder sbUpdateSql = null;
                    switch (newStatus)
                    {
                        case SystemConst.ASSETS_STATUS.REQUEST:
                            sbUpdateSql = ReadSqlFile("SQL_L0402_U01");
                            break;
                        case SystemConst.ASSETS_STATUS.DEP_APPROVED:
                            sbUpdateSql = ReadSqlFile("SQL_L0402_U02");
                            break;
                        case SystemConst.ASSETS_STATUS.ACC_APPROVED:
                            sbUpdateSql = ReadSqlFile("SQL_L0402_U03");
                            break;
                        case SystemConst.ASSETS_STATUS.MODYFING:
                            sbUpdateSql = ReadSqlFile("SQL_L0402_U04");
                            break;
                    }
                    sqlText = sbUpdateSql.ToString();
                    //タイムスタンプが未設定の場合は現在日時を設定する。
                    if (!model.Query.TimeStamp.HasValue)
                        model.Query.TimeStamp = GetSysdate();
                    var cnt = 0;
                    foreach (var key in targetKeys)
                    {
                        if (key.Length <= 2) { continue; }
                        model.Query.SetAssetsKey = key;
                        var parameters = new OracleParameters();
                        parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                        parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                        parameters.Add("REVISION", model.Query.SetRevision);
                        parameters.Add("LOGIN_USER", userId);
                        parameters.Add("NEW_STATUS", newStatus);
                        parameters.Add("PROGRAM_ID", model.ScreenId);
                        parameters.Add("LOCK_DATETIME", model.Query.TimeStampDate + model.Query.TimeStampTime);
                        cnt += dao.Execute(sqlText, parameters);
                    }
                    if (cnt < targetKeys.Count)
                    {
                        //更新件数が対象件数より少ない場合は、排他エラーとする。
                        //ロールバック
                        tran.Rollback();
                        return -1;
                    }
                    //コミット
                    tran.Commit();
                    return cnt;
                }
                catch (Exception)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
        }

        /// <summary>
        /// 固定資産管理台帳のデータを削除する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <param name="curStatus"></param>
        /// <returns></returns>
        public int DeleteData(L0402Model model, string userId, string curStatus, bool isAdmin, string[] budgetList)
        {
            int cnt = 0;
            int cnt2 = 0;
            bool bZeroAMOUNT = true;
            //削除対象の固定資産番号を取得する。
            List<string> targetKeys = new List<string>();
            List<string> targetKeys_Order = new List<string>();
            StringBuilder sbSelectSql = ReadSqlFile("SQL_L0402_S03");
            StringBuilder sbWhere = new StringBuilder();
            StringBuilder sbBumon = new StringBuilder();
            StringBuilder sbPBumon = new StringBuilder();
            if (!isAdmin)
            {
                if (budgetList.Length > 0)
                {
                    sbWhere.AppendLine(" AND (");
                    foreach (string budget in budgetList)
                        if (sbBumon.Length == 0)
                        {
                            sbBumon.AppendLine(" L210D.BUMON_CODE IN (");
                            sbBumon.AppendLine("'" + budget + "'");
                            sbPBumon.AppendLine(" L210D.PLAN_BUMON_CODE IN (");
                            sbPBumon.AppendLine("'" + budget + "'");
                        }
                        else
                        {
                            sbBumon.AppendLine(",'" + budget + "'");
                            sbPBumon.AppendLine(",'" + budget + "'");
                        }
                    sbBumon.AppendLine(" ) ");
                    sbPBumon.AppendLine(" ) ");
                    //管理部門コードと計画部門コードの条件を連結
                    sbWhere.AppendLine(sbBumon.ToString());
                    sbWhere.AppendLine(" OR ");
                    sbWhere.AppendLine(sbPBumon.ToString());
                    sbWhere.AppendLine(" ) ");
                }
                else
                    //予算単位設定がない場合、処理不可
                    sbWhere.AppendLine(" AND 1 = 0 ");
            }
            string sqlText = sbSelectSql.ToString().Replace("#WHERE#", sbWhere.ToString());
            //対象レコードを固定資産番号と現在ステータスを条件に取得する。
            foreach (string selectedKey in model.SelectedKeys)
            {
                //キーを分割する
                if (selectedKey.Length <= 2) { continue; }
                model.Query.SetAssetsKey = selectedKey;
                OracleParameters parameters = new OracleParameters();
                parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                parameters.Add("STATUS", curStatus);
                parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                parameters.Add("REVISION", model.Query.SetRevision);
                DataTable selectTable = dao.Select(sqlText, parameters);
                if (selectTable != null && selectTable.Rows.Count > 0)
                {
                    if (selectTable.Rows[0]["AMOUNT"].ToString() == "0" || selectTable.Rows[0]["AMOUNT"].ToString().Trim() == string.Empty)
                        //金額０円
                        bZeroAMOUNT = true;
                    else
                        bZeroAMOUNT = false;
                    // 固定資産管理台帳
                    if (!targetKeys.Contains(selectedKey))
                        //現在ステータスと同じステータスのレコードを更新対象とする。
                        targetKeys.Add(selectedKey);
                    if (!targetKeys_Order.Contains(selectedKey) && !bZeroAMOUNT)
                        //現在ステータスと同じステータスのレコードを更新対象とする。
                        targetKeys_Order.Add(selectedKey);
                }
            }
            using (var tran = dao.BeginTrans())
                try
                {
                    // 固定資産管理台帳
                    sqlText = ReadSqlFile("SQL_L0402_D01").ToString();
                    foreach (var key in targetKeys)
                    {
                        if (key.Length <= 2) continue;
                        model.Query.SetAssetsKey = key;
                        var parameters = new OracleParameters();
                        parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                        parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                        parameters.Add("REVISION", model.Query.SetRevision);
                        cnt += dao.Execute(sqlText, parameters);
                    }
                    // 発注振分情報
                    sqlText = ReadSqlFile("SQL_L0402_D02").ToString();
                    foreach (var key in targetKeys_Order)
                    {
                        if (key.Length <= 2) continue;
                        model.Query.SetAssetsKey = key;
                        var parameters = new OracleParameters();
                        parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                        parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                        parameters.Add("REVISION", model.Query.SetRevision);
                        cnt2 += dao.Execute(sqlText, parameters);
                    }
                    if (cnt < targetKeys.Count || cnt2 < targetKeys_Order.Count)
                    {
                        //更新件数が対象件数より少ない場合は、排他エラーとする。
                        //ロールバック
                        tran.Rollback();
                        return -1;
                    }
                    //コミット
                    tran.Commit();
                    return cnt;
                }
                catch (Exception)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
        }

        /// <summary>
        /// 固定資産管理台帳の連携ファイル出力日時を更新する
        /// </summary>
        /// <param name="model"></param>
        /// <param name="userId"></param>
        /// <returns></returns>
        public int UpdateFileOut(L0402Model model, string userId)
        {
            //更新対象の固定資産管理番号を取得する。
            List<string> targetKeys = new List<string>();
            //対象レコードを検索データから取得する。
            foreach (DataRow dtRow in model.OutResult.Table.Rows)
                targetKeys.Add(dtRow["ROWKEY"].ToString());
            using (var tran = dao.BeginTrans())
                try
                {
                    string sqlText = ReadSqlFile("SQL_L0402_U08").ToString();
                    //タイムスタンプが未設定の場合は現在日時を設定する。
                    if (!model.Query.TimeStamp.HasValue)
                        model.Query.TimeStamp = GetSysdate();
                    var cnt = 0;
                    foreach (var key in targetKeys)
                    {
                        if (key.Length <= 2) continue;
                        model.Query.SetAssetsKey = key;
                        var parameters = new OracleParameters();
                        parameters.Add("NEW_STATUS", SystemConst.ASSETS_STATUS.OUTPUT);
                        parameters.Add("CCN", SystemConst.CCN_DEFAULT);
                        parameters.Add("ASSETS_NO", model.Query.SetAssetsNo);
                        parameters.Add("REVISION", model.Query.SetRevision);
                        parameters.Add("LOGIN_USER", userId);
                        parameters.Add("STATUS_FROM", SystemConst.ASSETS_STATUS.ACC_APPROVED);
                        parameters.Add("STATUS_TO", SystemConst.ASSETS_STATUS.OUTPUT);
                        parameters.Add("EXPENSES_FLAG", SystemConst.EXPENSES_FLAG.NO);
                        parameters.Add("PROGRAM_ID", model.ScreenId);
                        parameters.Add("LOCK_DATETIME", model.Query.TimeStampDate + model.Query.TimeStampTime);
                        cnt += dao.Execute(sqlText, parameters);
                    }
                    if (cnt < targetKeys.Count)
                    {
                        //更新件数が対象件数より少ない場合は、排他エラーとする。
                        //ロールバック
                        tran.Rollback();
                        return -1;
                    }
                    //コミット
                    tran.Commit();
                    return cnt;
                }
                catch (Exception)
                {
                    //ロールバック
                    if (tran.Connection.State == ConnectionState.Open)
                        tran.Rollback();
                    throw;
                }
        }

        /// <summary>
        /// 固定資産一覧取得
        /// </summary>
        /// <param name="query"></param>
        /// <param name="isFile"></param>
        /// <returns></returns>
        private DataTable SelectList(L0402Model.L0402Query query, bool isFile = false)
        {
            StringBuilder sqlCommand = new StringBuilder();
            StringBuilder sqlCondition = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            if (!query.F_FILE_OUT)
                //通常検索
                sqlCommand = ReadSqlFile("SQL_L0402_S01");
            else
            {
                //ファイル出力（連携）
                sqlCommand = ReadSqlFile("SQL_L0402_S02");
                //指定ありの場合、条件を設定する。
                oraParams.Add("div_no", SystemConst.DIV_NO.ASSETS_USE_DTL_LINK);
            }
            //検索条件の指定
            sqlCondition.AppendLine(" WHERE ");
            //会社コード
            sqlCondition.AppendLine(" C_L210D.CCN = :ccn");
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            //固定資産番号
            if (!string.IsNullOrWhiteSpace(query.ASSETS_NO))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.ASSETS_NO LIKE :assets_no ");
                string sAssetsNo = query.ASSETS_NO + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.ASSETS_NO_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sAssetsNo = "%" + sAssetsNo;
                oraParams.Add("assets_no", sAssetsNo);
            }
            //版数
            if (!string.IsNullOrWhiteSpace(query.REVISION))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.REVISION = :revision ");
                oraParams.Add("revision", query.REVISION);
            }
            //経費
            if (query.EXPENSES_FLAG)
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.EXPENSES_FLAG = :expenses_flg ");
                oraParams.Add("expenses_flg", SystemConst.EXPENSES_FLAG.YES);
            }
            //ステータス
            if (!isFile && !string.IsNullOrWhiteSpace(query.STATUS))
            {
                sqlCondition.AppendLine(" AND C_L210D.STATUS = :status ");
                oraParams.Add("status", query.STATUS);
            }
            //作成元
            if (isFile)
            {
                sqlCondition.AppendLine(" AND C_L210D.INSERT_ID <> :insert_id ");
                oraParams.Add("insert_id", SystemConst.ASSETS_INSERT_ID.ACCOUNT);
            }
            else if (!string.IsNullOrWhiteSpace(query.ASSETS_SRC))
                //指定ありの場合、条件を設定する。
                switch (query.ASSETS_SRC)
                {
                    case SystemConst.ASSETS_SRC.ACCOUNT:
                        sqlCondition.AppendLine(" AND C_L210D.INSERT_ID = :insert_id ");
                        oraParams.Add("insert_id", SystemConst.ASSETS_INSERT_ID.ACCOUNT);
                        break;

                    case SystemConst.ASSETS_SRC.PEVEWAP:
                        sqlCondition.AppendLine(" AND C_L210D.INSERT_ID <> :insert_id ");
                        oraParams.Add("insert_id", SystemConst.ASSETS_INSERT_ID.ACCOUNT);
                        break;

                    default:
                        break;
                }
            //ファイル出力（連携）条件追加
            if (query.F_FILE_OUT == true)
            {
                // ステータスが「経理承認済」または「出力済」
                sqlCondition.AppendLine(" AND (C_L210D.STATUS >= :status_f1 ");
                sqlCondition.AppendLine(" AND C_L210D.STATUS <= :status_f2 ");
                sqlCondition.AppendLine(" )");
                oraParams.Add("status_f1", SystemConst.ASSETS_STATUS.ACC_APPROVED);
                oraParams.Add("status_f2", SystemConst.ASSETS_STATUS.OUTPUT);
                // 経費でない
                sqlCondition.AppendLine(" AND C_L210D.EXPENSES_FLAG <> :expenses_flg_f ");
                oraParams.Add("expenses_flg_f", SystemConst.EXPENSES_FLAG.YES);
            }
            //固定資産名
            if (!string.IsNullOrWhiteSpace(query.ASSETS_NAME))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.ASSETS_NAME LIKE :assets_name ");
                string sAssetsName = query.ASSETS_NAME + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.ASSETS_NAME_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sAssetsName = "%" + sAssetsName;
                oraParams.Add("assets_name", sAssetsName);
            }
            //備考
            if (!string.IsNullOrWhiteSpace(query.REMARKS))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.REMARKS LIKE :remarks ");
                string sRemarks = query.REMARKS + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.REMARKS_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sRemarks = "%" + sRemarks;
                oraParams.Add("remarks", sRemarks);
            }
            //償却予定期間
            if (!string.IsNullOrWhiteSpace(query.REPAY_EXPECTED_FROM))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_EXPECTED_DATE,'YYYY/MM/DD') >= :reply_expected_from ");
                oraParams.Add("reply_expected_from", query.REPAY_EXPECTED_FROM);
            }
            if (!string.IsNullOrWhiteSpace(query.REPAY_EXPECTED_TO))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_EXPECTED_DATE,'YYYY/MM/DD') <= :reply_expected_to ");
                oraParams.Add("reply_expected_to", query.REPAY_EXPECTED_TO);
            }
            //償却期間
            if (!string.IsNullOrWhiteSpace(query.REPAY_FROM))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_DATE,'YYYY/MM/DD') >= :reply_from ");
                oraParams.Add("reply_from", query.REPAY_FROM);
            }
            if (!string.IsNullOrWhiteSpace(query.REPAY_TO))
            {
                sqlCondition.AppendLine(" AND TO_CHAR(C_L210D.REPAY_DATE,'YYYY/MM/DD') <= :reply_to ");
                oraParams.Add("reply_to", query.REPAY_TO);
            }
            // 計画部門
            bool inputPlan = false;
            bool inputKan = false;
            if (!string.IsNullOrWhiteSpace(query.PLAN_BUMON_CODE))
                inputPlan = true;
            // 管理部門
            if (!string.IsNullOrWhiteSpace(query.BUMON_CODE))
                inputKan = true;
            if (inputPlan)
            {
                sqlCondition.AppendLine(" AND C_L210D.PLAN_BUMON_CODE = :plan_bumon_code ");
                oraParams.Add("plan_bumon_code", query.PLAN_BUMON_CODE);
            }
            if (inputKan)
            {
                sqlCondition.AppendLine(" AND C_L210D.BUMON_CODE = :bumon_code ");
                oraParams.Add("bumon_code", query.BUMON_CODE);
            }
            //機番
            if (!string.IsNullOrWhiteSpace(query.MODEL_NUMBER))
            {
                //指定ありの場合、条件を設定する。
                sqlCondition.AppendLine(" AND C_L210D.MODEL_NUMBER LIKE :model_number ");
                string sModelNumber = query.MODEL_NUMBER + "%";
                //部分一致の場合は、先頭にも'%'を付加する。
                if (query.MODEL_NUMBER_SRCH_METHOD == SystemConst.SEARCH_METHOD.PARTIAL)
                    sModelNumber = "%" + sModelNumber;
                oraParams.Add("model_number", sModelNumber);
            }
            // 伝票番号
            if (!string.IsNullOrWhiteSpace(query.PO_NUM))
            {
                sqlCondition.Append(" AND EXISTS ");
                sqlCondition.Append(" ( SELECT 1 FROM C_L209D ");
                sqlCondition.Append(" WHERE C_L209D.CCN = C_L210D.CCN ");
                sqlCondition.Append(" AND TRIM(C_L209D.PO_NUM) =  :po_num ");
                sqlCondition.Append(" AND C_L209D.ASSETS_NO = C_L210D.ASSETS_NO ");
                sqlCondition.Append(" AND C_L209D.REVISION = C_L210D.REVISION ) ");
                oraParams.Add("po_num", query.PO_NUM);
            }
            // 稟議決裁番号
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_NO))
            {
                sqlCondition.Append(" AND C_L210D.APPROVAL_NO = :approvalNo ");
                oraParams.Add("approvalNo", query.APPROVAL_NO);
            }
            // 稟議枝番
            if (!string.IsNullOrWhiteSpace(query.APPROVAL_BNO))
            {
                sqlCondition.Append(" AND C_L210D.APPROVAL_BNO = :approvalBNo ");
                oraParams.Add("approvalBNo", query.APPROVAL_BNO);
            }
            sqlCommand.AppendLine(sqlCondition.ToString());
            //並び順：固定資産番号 版数
            sqlCommand.AppendLine(" ORDER BY C_L210D.ASSETS_NO, C_L210D.REVISION");
            DataTable result = dao.Select(sqlCommand.ToString(), oraParams);
            //タイムスタンプを設定
            query.TimeStamp = GetSysdate();
            return result;
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0402Model model)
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
