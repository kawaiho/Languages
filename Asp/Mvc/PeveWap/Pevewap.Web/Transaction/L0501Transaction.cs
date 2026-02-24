using Oracle.DataAccess.Client;
using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Transaction;
using Pevewap.Core.Util;
using Pevewap.Web.Models;
using System;
using System.Data;
using System.Text;

namespace Pevewap.Web.Transaction
{
    /// <summary>
    /// 処理予算単位設定メンテナンストランザクションクラス
    /// </summary>
    public class L0501Transaction : BaseTransaction
    {

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dao"></param>
        public L0501Transaction(DataAccesObject dao) : base(dao) { }

        #endregion

        #region メソッド

        /// <summary>
        /// 画面の一覧情報を取得する
        /// </summary>
        /// <param name="model">モデル</param>
        /// <param name="isAll">全件取得</param>
        public void Search(L0501Model model, bool isAll = false)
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
            model.Result.Table = selectResult;
            //ROWNUMの値を1から振り直す。
            int rownum = 1;
            int rowidx = 1;
            foreach (DataRow row in model.Result.Table.Rows)
            {
                row["ROWNUM"] = rownum++;
                row["ROWIDX"] = rowidx++;
                row["ROWKEY"] = row["ROWNUM"];
            }
            //検索結果を表示用に変換する。
            this.ConvertValueForView(model);
        }

        /// <summary>
        /// 編集されたグリッドの値をクライアント編集前の検索結果に反映
        /// model:編集後 、table :編集前
        /// </summary>
        /// <param name="model">クライアント編集後の検索結果</param>
        /// <param name="table">クライアント編集前の検索結果</param>
        /// <returns></returns>
        public void SaveGridInputValue(L0501Model model, DataTable table)
        {
            int index = 0;
            int editRow = model.GridEdit.Count;
            // 編集を反映
            foreach (DataRow row in table.Rows)
            {
                if (index < editRow)
                {
                    row[model.Result.CHECKED.Name] = model.GridEdit[index].CHECKED;
                    row[model.Result.BUDGET_UM.Name] = model.GridEdit[index].BUDGET_UM;
                    row[model.Result.BUDGET_NAME.Name] = model.GridEdit[index].BUDGET_NAME;
                    row[model.Result.EFFBEG_DATE.Name] = model.GridEdit[index].EFFBEG_DATE;
                    row[model.Result.EFFEND_DATE.Name] = model.GridEdit[index].EFFEND_DATE;
                    row[model.Result.ENABLED.Name] = model.GridEdit[index].ENABLED;
                    row[model.Result.CHECKED_UPDATE_FLAG.Name] = (model.GridEdit[index].CHECKED_UPDATE_FLAG != null) ? SystemConst.Common.ON.ToString() : SystemConst.Common.OFF.ToString();
                }
                else
                {
                    row[model.Result.ROWKEY.Name] = index + 1;
                    row[model.Result.ROWNUM.Name] = index + 1;
                    row[model.Result.ROWIDX.Name] = index + 1;
                    row[model.Result.USER_ID.Name] = string.Empty;
                    row[model.Result.MBR_UID.Name] = string.Empty;
                    row[model.Result.ENABLED.Name] = string.Empty;
                    row[model.Result.CHECKED_UPDATE_FLAG.Name] = string.Empty;
                }
                index++;
            }
            //選択行(チェックボックス)を取得
            string[] selectedKeys = null;
            if (model.SelectedKeys != null && 0 < model.SelectedKeys.Count)
            {
                selectedKeys = new string[model.SelectedKeys.Count];
                model.SelectedKeys.CopyTo(selectedKeys);
            }
            if (selectedKeys != null)
                //選択行を設定
                foreach (string key in selectedKeys)
                {
                    DataRow[] selectedRows = table.Select(string.Format("ROWKEY='{0}'", key));
                    if (selectedRows != null)
                        foreach (DataRow row in selectedRows)
                            row["CHECKED"] = "checked";
                }
        }

        /// <summary>
        /// 追加処理
        /// </summary>
        /// <param name="model">L0501Model</param>
        /// <param name="errorKey">エラー発生キー</param>
        /// <param name="errorKey2">エラー発生キー2</param>
        /// <returns>件数</returns>
        public int Create(L0501Model model, ref string errorKey, ref string errorKey2)
        {
            DateTime? sysdate = GetSysdate();
            using (var trans = dao.BeginTrans())
                try
                {
                    int cnt = 0;
                    int addCnt = 0;
                    // 削除処理を行う。
                    foreach (var removeBudget in model.Result.REMOVE_BUDGET_UM)
                    {
                        DataTable dt = this.SelectL102(removeBudget.Item1, removeBudget.Item2);
                        if (dt.Rows.Count > 0)
                        {
                            var lock_date = dt.Rows[0][model.Result.LOCK_DATE.Name].ToString();
                            var lock_time = dt.Rows[0][model.Result.LOCK_TIME.Name].ToString();
                            if (removeBudget.Item3 == lock_date && removeBudget.Item4 == lock_time)
                            {
                                // 対象ユーザの処理予算を削除(※0件でもエラーとはしない。)
                                cnt = this.DeleteL102(removeBudget.Item1, removeBudget.Item2);
                                if (cnt == 0) throw new ApplicationException("Updated.");
                            }
                            else
                                // LOCK_DATE & LOCK_TIMEが異なる場合は、処理を中断する。
                                throw new ApplicationException("Updated.");
                        }
                    }
                    // 追加処理（更新処理）を行う。
                    foreach (DataRow row in model.Result.Table.Rows)
                    {
                        // *****追加したレコードの場合、INSERTを発行する。***********************************
                        if (row[model.Result.ACTION_CD.Name].ToString() == L0501Model.ACTION_CD_CREATE)
                        {
                            errorKey = row[model.Result.BUDGET_UM.Name].ToString();
                            errorKey2 = row[model.Result.MBR_NAME.Name].ToString();
                            cnt = this.InsertL102(model, row, sysdate);
                            if (cnt == 0) throw new ApplicationException("failed.");
                            addCnt++;
                        }
                        else
                        {
                            // *****更新処理の場合、DELETE&INSERTを行う。***********************************
                            // DBに対象データが存在するかチェック
                            // →存在した場合で、LOCK_DATEとLOCK_TIMEが変更されていなければ
                            // DELETE&INSERTする。※
                            DataTable dt = this.SelectL102(row[model.Result.ORIGINAL_USER_ID.Name].ToString(), row[model.Result.ORIGINAL_BUDGET_UM.Name].ToString());
                            errorKey = row[model.Result.BUDGET_UM.Name].ToString();
                            errorKey2 = row[model.Result.MBR_NAME.Name].ToString();
                            if (dt.Rows.Count > 0)
                            {
                                var lock_date = dt.Rows[0][model.Result.LOCK_DATE.Name].ToString();
                                var lock_time = dt.Rows[0][model.Result.LOCK_TIME.Name].ToString();
                                if (row[model.Result.LOCK_DATE.Name].ToString() == lock_date && row[model.Result.LOCK_TIME.Name].ToString() == lock_time)
                                {
                                    //元レコードとLOCK日時が同じ場合、元レコードを削除する
                                    //編集後のユーザ・予算単位を削除してINSERTする
                                    // 対象ユーザの処理予算を削除(※0件でもエラーとはしない。)
                                    cnt = this.DeleteL102(row[model.Result.ORIGINAL_USER_ID.Name].ToString(), row[model.Result.ORIGINAL_BUDGET_UM.Name].ToString());
                                    cnt = this.DeleteL102(row[model.Result.USER_ID.Name].ToString(), row[model.Result.BUDGET_UM.Name].ToString());
                                    cnt = this.InsertL102(model, row, sysdate);
                                    if (cnt == 0) throw new ApplicationException("failed.");
                                    addCnt++;
                                }
                                else
                                {
                                    //元レコードとLOCK日時が異なる場合、元レコードと同一のユーザ・予算単位は、
                                    //上記LOCK日時が同じ場合の処理で登録されたものであるため、削除しない。
                                    //画面のユーザ・予算単位を削除してINSERTする
                                    // 対象ユーザの処理予算を削除(※0件でもエラーとはしない。)
                                    cnt = this.DeleteL102(row[model.Result.USER_ID.Name].ToString(), row[model.Result.BUDGET_UM.Name].ToString());
                                    cnt = this.InsertL102(model, row, sysdate);
                                    if (cnt == 0) throw new ApplicationException("failed.");
                                    addCnt++;
                                }
                            }
                            else
                            {
                                //画面のユーザ・予算単位を削除(ポカ除け)してINSERTする
                                // 対象ユーザの処理予算を削除(※0件でもエラーとはしない。)
                                cnt = this.DeleteL102(row[model.Result.USER_ID.Name].ToString(), row[model.Result.BUDGET_UM.Name].ToString());
                                cnt = this.InsertL102(model, row, sysdate);
                                if (cnt == 0) throw new ApplicationException("failed.");
                                addCnt++;
                            }
                        }
                    }
                    dao.CommitTrans(trans);
                    return addCnt;
                }
                catch (OracleException ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    // ORA-00001: 一意制約エラーの場合、-2を返す。
                    if (ex.Number == 1)
                        return -2;
                    else
                        throw;
                }
                catch (Exception ex)
                {
                    if (dao.Conncetion.State != ConnectionState.Closed)
                        dao.RollbackTrans(trans);
                    if (ex.Message == "Updated.")
                        return -1;
                    else
                        throw;
                }
        }

        /// <summary>
        /// 処理予算単位追加
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        private int InsertL102(L0501Model model, DataRow dr, DateTime? sysdate)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0501_A01");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("user_id", dr[model.Result.USER_ID.Name]);
            oraParam.Add("manage_budget", StringUtil.ToDbStrVal(dr[model.Result.BUDGET_UM.Name]));
            string update_Flag = (dr[model.Result.CHECKED_UPDATE_FLAG.Name].ToString() == SystemConst.Common.ON.ToString()) ? "Y" : "";
            oraParam.Add("update_flag", StringUtil.ToDbStrVal(update_Flag));
            oraParam.Add("effbeg_date", dr[model.Result.EFFBEG_DATE.Name]);
            oraParam.Add("effend_date", dr[model.Result.EFFEND_DATE.Name]);
            oraParam.Add("lock_date", sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE));
            oraParam.Add("lock_time", StringUtil.ToDbStrVal(sysdate.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME)));
            oraParam.Add("insert_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("insert_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("insert_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            oraParam.Add("update_dtm", StringUtil.ToDbStrVal(sysdate.Value.ToString()));
            oraParam.Add("update_program", StringUtil.ToDbStrVal(model.ScreenId));
            oraParam.Add("update_id", StringUtil.ToDbStrVal(model.Query.UPDATE_ID));
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 処理予算単位削除
        /// </summary>
        /// <param name="model"></param>
        /// <returns></returns>
        private int DeleteL102(string user_id, string budget_um)
        {
            StringBuilder sqlCommand = ReadSqlFile("SQL_L0501_D01");
            OracleParameters oraParam = new OracleParameters();
            // 更新条件のセット
            oraParam.Add("ccn", SystemConst.CCN_DEFAULT);
            oraParam.Add("user_id", user_id);
            oraParam.Add("manage_budget", budget_um);
            return dao.Execute(sqlCommand.ToString(), oraParam);
        }

        /// <summary>
        /// 処理予算単位設定情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectL102(string user_id, string budget_um)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0501_S02");
            OracleParameters oraParams = new OracleParameters();
            // 会社コード
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            // ユーザID
            oraParams.Add("user_id", user_id);
            // 予算単位
            oraParams.Add("manage_budget", budget_um);
            return dao.Select(sql.ToString(), oraParams);
        }

        /// <summary>
        /// 処理予算単位設定情報取得
        /// </summary>
        /// <param name="query">検索条件</param>
        /// <returns></returns>
        private DataTable SelectList(L0501Model.L0501Query query)
        {
            StringBuilder sql = ReadSqlFile("SQL_L0501_S01");
            StringBuilder sqlWhere = new StringBuilder();
            OracleParameters oraParams = new OracleParameters();
            // 会社コード
            oraParams.Add("ccn", SystemConst.CCN_DEFAULT);
            if (!string.IsNullOrWhiteSpace(query.MBR_UID))
            {
                // ユーザID
                sqlWhere.AppendLine(" AND C_L102D.USER_ID = :user_id ");
                oraParams.Add("user_id", query.MBR_UID);
            }
            else if (!string.IsNullOrWhiteSpace(query.MBR_CODE))
            {
                // ユーザコード
                sqlWhere.AppendLine(" AND MBR.MBR_CODE = :mbr_code ");
                oraParams.Add("mbr_code", query.MBR_CODE);
            }
            if (query.VALID && !query.INVALID)
                // 有効期限内==true && 有効期限外 == false
                sqlWhere.AppendLine(" AND (TRUNC(SYSDATE) BETWEEN TRUNC(C_L102D.EFFBEG_DATE) AND TRUNC(C_L102D.EFFEND_DATE)) ");
            else if (!query.VALID && query.INVALID)
                // 有効期限内==false && 有効期限外 == true
                sqlWhere.AppendLine(" AND (NOT TRUNC(SYSDATE) BETWEEN TRUNC(C_L102D.EFFBEG_DATE) AND TRUNC(C_L102D.EFFEND_DATE)) ");
            else if (query.VALID && query.INVALID)
            {
                // 有効期限内==true && 有効期限外 == true
                sqlWhere.AppendLine(" AND (TRUNC(SYSDATE) BETWEEN TRUNC(C_L102D.EFFBEG_DATE) AND TRUNC(C_L102D.EFFEND_DATE) ");
                sqlWhere.AppendLine(" OR (NOT TRUNC(SYSDATE) BETWEEN TRUNC(C_L102D.EFFBEG_DATE) AND TRUNC(C_L102D.EFFEND_DATE))) ");
            }
            // 今年度
            oraParams.Add("currentY", query.CurrentYear);
            string sqlText = sql.ToString().Replace("#WHERE#", sqlWhere.ToString());
            return dao.Select(sqlText, oraParams);
        }

        /// <summary>
        /// DB取得値をView表示形式に変換
        /// </summary>
        /// <param name="model"></param>
        private void ConvertValueForView(L0501Model model)
        {
            var result = model.Result;
            foreach (DataRow row in result.Table.Rows)
            {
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
                // 有効列を文字列に変更する。"1"=>○ "0"=>×
                if (row["ENABLED"].ToString() == "1")
                    row["ENABLED"] = "○";
                else
                    row["ENABLED"] = "×";
                // 有効列を文字列に変更する。"1"=>○ "0"=>×
                if (row["CHECKED_UPDATE_FLAG"].ToString() == "Y")
                    row["CHECKED_UPDATE_FLAG"] = SystemConst.Common.ON.ToString();
                else
                    row["CHECKED_UPDATE_FLAG"] = SystemConst.Common.OFF.ToString();
            }
        }

        #endregion
    }
}