using Pevewap.Core.Const;
using Pevewap.Core.Models;
using Pevewap.Core.Util;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0203Model
    /// </summary>
    public class L0203Model : BaseModel
    {

        #region 定数

        /// <summary>
        /// 行ステータス：変更なし
        /// </summary>
        public const int ROW_STATUS_NO_CHANGE = 0;

        /// <summary>
        /// 行ステータス：変更
        /// </summary>
        public const int ROW_STATUS_MODIFY = 1;

        /// <summary>
        /// 行ステータス：新規追加
        /// </summary>
        public const int ROW_STATUS_ADD_NEW = 2;

        #endregion

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0203Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0203Result Result { get; set; }

        /// <summary>
        /// グリッド編集
        /// </summary>
        public List<L0203GridEdit> GridEdit { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        /// <summary>
        /// 登録/更新件数
        /// </summary>
        public int UpdateCount { get; set; }

        ///// <summary>
        ///// 残金額
        ///// </summary>
        public string EmainingAmt
        {
            get
            {
                return GetEmainingAmt().ToString("#,0");
            }
        }

        ///// <summary>
        ///// 明細合計(稟議決裁金額)
        ///// </summary>
        public string ApprovedAmtSum
        {
            get
            {
                return Result.Table.AsEnumerable().Sum(dr => StringUtil.ToDecimal(dr["L206_APPROVED_AMT"])).ToString("#,0");
            }
        }

        ///// <summary>
        ///// 明細合計(発注済金額)
        ///// </summary>
        public string OrderedAmtSum
        {
            get
            {
                decimal orderedAmt = 0;
                decimal currOrderedSum = 0;
                if (Result.Table != null && 0 < Result.Table.Rows.Count)
                {
                    orderedAmt = Result.Table.AsEnumerable().Sum(dr => StringUtil.ToDecimal(dr["L206_ORDERED_AMT"]));
                    currOrderedSum = Result.Table.AsEnumerable().Sum(dr => StringUtil.ToDecimal(dr["L206_CURR_ORDERED_SUM"]));
                }
                return orderedAmt.ToString("#,0") + "(" + currOrderedSum.ToString("#,0") + ")";
            }
        }
        
        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0203Model()
        {
            this.Query = new L0203Query();
            this.Result = new L0203Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region メソッド

        /// <summary>
        /// 残金額取得
        /// </summary>
        /// <returns></returns>
        public decimal GetEmainingAmt()
        {
            decimal approvedAmt = 0;
            decimal approvedAmtSum = 0;
            if (Result.Table != null && 0 < Result.Table.Rows.Count)
            {
                approvedAmt = StringUtil.ToDecimal(Result.Table.Rows[0]["APPROVED_AMT"]);
                approvedAmtSum = Result.Table.AsEnumerable().Sum(dr => StringUtil.ToDecimal(dr["L206_APPROVED_AMT"]));
            }
            return (approvedAmt - approvedAmtSum);
        }

        #endregion

        #region クラス

        /// <summary>
        /// 画面遷移受け渡しパラメータ
        /// </summary>
        public class L0203Param
        {

            #region プロパティ

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位種別
            /// </summary>
            public string SELECT_KB { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0203Param()
            {
                SELECT_KB = SystemConst.BUDGET_SELECT_KB.MAST_CONTRACT;
            }

            #endregion

        }

        /// <summary>
        /// グリッド編集モデル
        /// </summary>
        public class L0203GridEdit : GridEditModel
        {

            #region プロパティ

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string L206_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称 
            /// </summary>
            public string L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 発注予算単位 
            /// </summary>
            public string L206_CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 稼働予定日 
            /// </summary>
            public string L206_RUNNING_PLAN_DATE { get; set; }

            /// <summary>
            /// 稟議決裁金額
            /// </summary>
            public string L206_APPROVED_AMT { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0203Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移先画面パラメータ
            /// </summary>
            public string REDIRECT_PARAM { get; set; }

            /// <summary>
            /// 検索画面処理対象項目
            /// </summary>
            public string TARGET { get; set; }

            /// <summary>
            /// タイムスタンプ
            /// </summary>
            public DateTime? TimeStamp { get; set; }

            /// <summary>
            /// タイムスタンプ日付
            /// </summary>
            public string TimeStampDate 
            {
                get
                {
                    if (TimeStamp.HasValue)
                        return TimeStamp.Value.ToString(SystemConst.MS_FORMAT.LOCK_DATE);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// タイムスタンプ時刻
            /// </summary>
            public string TimeStampTime
            {
                get
                {
                    if (TimeStamp.HasValue)
                        return TimeStamp.Value.ToString(SystemConst.MS_FORMAT.LOCK_TIME);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 事業計画番号
            /// </summary>
            public string BUSINESS_PLAN_NO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 期間開始
            /// </summary>
            public string PERIOD_BEG { get; set; }

            /// <summary>
            /// 期間終了
            /// </summary>
            public string PERIOD_END { get; set; }

            /// <summary>
            /// 起案予算単位
            /// </summary>
            public string DRAFT_BUDGET { get; set; }
            
            /// <summary>
            /// 起案予算単位名称
            /// </summary>
            public string DRAFT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 稟議種別
            /// </summary>
            public string APPROVAL_TYPE { get; set; }

            /// <summary>
            /// 稟議種別名称
            /// </summary>
            public string APPROVAL_TYPE_NAME { get; set; }

            /// <summary>
            /// 稟議決裁金額
            /// </summary>
            public string APPROVED_AMT { get; set; }

            /// <summary>
            /// 発注済金額
            /// </summary>
            public string ORDERED_AMT { get; set; }

            /// <summary>
            /// 期間開始(表示用)
            /// </summary>
            public string PERIOD_BEG_DISPLAY
            {
                get 
                {
                    return (string.IsNullOrWhiteSpace(PERIOD_BEG) || PERIOD_BEG.Length < 6) ? string.Empty : PERIOD_BEG.Substring(0, 4) + "/" + PERIOD_BEG.Substring(4, 2) + "/" + PERIOD_BEG.Substring(6, 2);
                }
                set 
                {
                    if (string.IsNullOrWhiteSpace(value))
                        PERIOD_BEG = string.Empty;
                    else
                        PERIOD_BEG = value.Replace("/", string.Empty);
                }
            }

            /// <summary>
            /// 期間終了(表示用)
            /// </summary>
            public string PERIOD_END_DISPLAY
            {
                get 
                {
                    return (string.IsNullOrWhiteSpace(PERIOD_END) || PERIOD_END.Length < 6) ? string.Empty : PERIOD_END.Substring(0, 4) + "/" + PERIOD_END.Substring(4, 2) + "/" + PERIOD_END.Substring(6, 2);
                }
                set 
                {
                    if (string.IsNullOrWhiteSpace(value))
                        PERIOD_END = string.Empty;
                    else
                        PERIOD_END = value.Replace("/", "");
                }
            }

            /// <summary>
            /// 注意書きURL
            /// </summary>
            public string CautionUrl { get; set; }

            /// <summary>
            /// 注意書きWindows幅
            /// </summary>
            public string CautionWidth { get; set; }

            /// <summary>
            /// 注意書きWindows高さ
            /// </summary>
            public string CautionHeight { get; set; }

            /// <summary>
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0203Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 初期表示時のデータテーブル(登録時の変更チェック用)
            /// </summary>
            public DataTable InitialTable;

            /// <summary>
            /// 稟議枝番
            /// [C_L206D.APPROVAL_BNO]
            /// </summary>
            public ResultColumn L206_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称 
            /// [C_L206D.SUBJECT_NAME]
            /// </summary>
            public ResultColumn L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 発注予算単位 
            /// [C_L206D.CONTRACT_BUDGET]
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位検索ボタン
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET_BUTTON { get; set; }

            /// <summary>
            /// 発注予算単位名称 
            /// [C_L206D.CONTRACT_BUDGET_NAME]
            /// </summary>
            public ResultColumn L206_CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 稼働予定日 
            /// [C_L206D.RUNNING_PLAN_DATE]
            /// </summary>
            public ResultColumn L206_RUNNING_PLAN_DATE { get; set; }

            /// <summary>
            /// 稟議決裁金額
            /// [C_L206D.APPROVED_AMT]
            /// </summary>
            public ResultColumn L206_APPROVED_AMT { get; set; }

            /// <summary>
            /// 発注済金額(表示用)
            /// [C_L206D.ORDERED_AMT_DISPLAY]
            /// </summary>
            public ResultColumn L206_ORDERED_AMT_DISPLAY { get; set; }

            /// <summary>
            /// 検収済金額
            /// [C_L206D.CHECKED_AMT]
            /// </summary>
            public ResultColumn L206_CHECKED_AMT { get; set; }

            /// <summary>
            /// 当年度稟議発注済合計
            /// [C_L206D.CURR_ORDERED_SUM]
            /// </summary>
            public ResultColumn L206_CURR_ORDERED_SUM { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0203Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L206_APPROVAL_BNO.Title = "稟議枝番";
                this.L206_SUBJECT_NAME.Title = "案件名称";
                this.L206_CONTRACT_BUDGET.Title = "発注予算単位";
                this.L206_CONTRACT_BUDGET_BUTTON.Title = "";
                this.L206_RUNNING_PLAN_DATE.Title = "稼働予定日";
                this.L206_APPROVED_AMT.Title = "稟議決裁金額";
                this.L206_ORDERED_AMT_DISPLAY.Title = "発注済金額(当年度)"; //発注済金額(当年度稟議発注済合計)
                this.L206_CHECKED_AMT.Title = "検収済金額";
                //項目非表示設定
                this.L206_CONTRACT_BUDGET_NAME.Visible = false;
                this.L206_CURR_ORDERED_SUM.Visible = false;
                //項目編集可/不可編集
                this.L206_APPROVAL_BNO.ReadOnly = true;
                this.L206_SUBJECT_NAME.CanEdit = true;
                this.L206_CONTRACT_BUDGET.CanEdit = true;
                this.L206_RUNNING_PLAN_DATE.CanEdit = true;
                this.L206_APPROVED_AMT.CanEdit = true;
                this.L206_ORDERED_AMT_DISPLAY.ReadOnly = true;
                this.L206_CHECKED_AMT.ReadOnly = true;
                //列タイプを設定
                this.L206_APPROVED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.L206_RUNNING_PLAN_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L206_CONTRACT_BUDGET_BUTTON.Type = ResultColumn.TYPE.BUTTON;
                //列の表示位置を設定
                this.L206_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L206_CONTRACT_BUDGET.Align = ResultColumn.ALIGN.CENTER;
                this.L206_ORDERED_AMT_DISPLAY.Align = ResultColumn.ALIGN.RIGHT;
                this.L206_CHECKED_AMT.Align = ResultColumn.ALIGN.RIGHT;
                //列幅を設定
                this.L206_APPROVAL_BNO.Width = 40;
                this.L206_SUBJECT_NAME.Width = 320;
                this.L206_CONTRACT_BUDGET.Width = 40;
                this.L206_RUNNING_PLAN_DATE.Width = 80;
                this.L206_APPROVED_AMT.Width = 120;
                this.L206_ORDERED_AMT_DISPLAY.Width = 160;
                this.L206_CHECKED_AMT.Width = 120;
                this.L206_CONTRACT_BUDGET_NAME.VisibleForSetUp = false;
                this.L206_CURR_ORDERED_SUM.VisibleForSetUp = false;
            }

            #endregion

            #region メソッド

            /// <summary>
            /// 初期検索時のデータテーブルを保持する。
            /// </summary>
            public void SaveInitialTable()
            {
                //テーブル構成を複製
                InitialTable = Table.Clone();
                //データを複製
                foreach (DataRow row in Table.Rows)
                    InitialTable.ImportRow(row);
            }

            /// <summary>
            /// 初期表示時から追加・変更のあった行データを取得する。
            /// </summary>
            /// <returns></returns>
            public DataRowCollection GetChangeRows()
            {
                DataTable changeDt = new DataTable();
                if (InitialTable == null || InitialTable.Rows.Count == 0)
                {
                    //初期表示時のDataTableがない場合は、現在のDataTableを全て複製する。
                    if (Table != null)
                    {
                        changeDt = Table.Clone();
                        foreach (DataRow row in Table.Rows)
                        {
                            row["ROW_STATUS"] = ROW_STATUS_ADD_NEW;
                            changeDt.ImportRow(row);
                        }
                    }
                    changeDt.AcceptChanges();
                    return changeDt.Rows;
                }
                else
                {
                    changeDt = InitialTable.Clone();
                    //初期表示時から変更・削除のあった行を抽出する。
                    foreach (DataRow initRow in InitialTable.Rows)
                    {
                        string approvalBno = StringUtil.ToStr(initRow["L206_APPROVAL_BNO"]);
                        string filter = "L206_APPROVAL_BNO = '" + approvalBno + "'";
                        DataRow[] rows = Table.Select(filter);
                        if (rows != null && 0 < rows.Length)
                            foreach (DataRow row in rows)
                            {
                                //案件名称の変更チェック
                                string initSubjectName = StringUtil.ToStr(initRow["L206_SUBJECT_NAME"]);
                                string subjectName = StringUtil.ToStr(row["L206_SUBJECT_NAME"]);
                                if (!initSubjectName.Equals(subjectName))
                                {
                                    //案件名称の変更レコードを更新対象レコードに追加
                                    row["ROW_STATUS"] = ROW_STATUS_MODIFY;
                                    changeDt.ImportRow(row);
                                    continue;
                                }
                                //発注予算単位の変更チェック
                                string initContractBudget = StringUtil.ToStr(initRow["L206_CONTRACT_BUDGET"]);
                                string contractBudget = StringUtil.ToStr(row["L206_CONTRACT_BUDGET"]);
                                if (!initContractBudget.Equals(contractBudget))
                                {
                                    //発注予算単位の変更レコードを更新対象レコードに追加
                                    row["ROW_STATUS"] = ROW_STATUS_MODIFY;
                                    changeDt.ImportRow(row);
                                    continue;
                                }
                                //稼働予定日の変更チェック
                                string initRunningPlanDate = StringUtil.ToStr(initRow["L206_RUNNING_PLAN_DATE"]);
                                string runningPlanDate = StringUtil.ToStr(row["L206_RUNNING_PLAN_DATE"]);
                                if (!initRunningPlanDate.Equals(runningPlanDate))
                                {
                                    //稼働予定日の変更レコードを更新対象レコードに追加
                                    row["ROW_STATUS"] = ROW_STATUS_MODIFY;
                                    changeDt.ImportRow(row);
                                    continue;
                                }
                                //稟議決裁金額の変更チェック
                                decimal initApprovedAmt = StringUtil.ToDecimal(initRow["L206_APPROVED_AMT"]);
                                decimal approvedAmt = StringUtil.ToDecimal(row["L206_APPROVED_AMT"]);
                                if (initApprovedAmt != approvedAmt)
                                {
                                    //稟議決裁金額の変更レコードを更新対象レコードに追加
                                    row["ROW_STATUS"] = ROW_STATUS_MODIFY;
                                    changeDt.ImportRow(row);
                                    continue;
                                }
                            }
                    }
                    //初期表示時から追加された行を抽出する。
                    foreach (DataRow row in Table.Rows)
                    {
                        string approvalBno = StringUtil.ToStr(row["L206_APPROVAL_BNO"]);
                        string filter = "L206_APPROVAL_BNO = '" + approvalBno + "'";
                        DataRow[] initRows = InitialTable.Select(filter);
                        if (initRows == null || initRows.Length == 0)
                        {
                            //追加レコードを更新対象レコードに追加
                            row["ROW_STATUS"] = ROW_STATUS_ADD_NEW;
                            changeDt.ImportRow(row);
                        }
                    }
                    changeDt.AcceptChanges();
                    return changeDt.Rows;
                }
            }

            #endregion

        }

        #endregion

    }
}
