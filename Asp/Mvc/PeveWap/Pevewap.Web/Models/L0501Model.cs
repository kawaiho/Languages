using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0501Model
    /// </summary>
    public class L0501Model : BaseModel
    {

        #region 定数

        /// <summary>
        /// ACTION_CD 追加文字列
        /// </summary>
        public static readonly string ACTION_CD_CREATE = "C";

        #endregion

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0501Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0501Result Result { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        /// <summary>
        /// グリッド編集
        /// </summary>
        public List<L0501GridEdit> GridEdit { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0501Model()
        {
            this.Query = new L0501Query();
            this.Result = new L0501Result();
            this.SelectedKeys = new List<string>();
            this.GridEdit = new List<L0501GridEdit>();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Default;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0501Query : QueryModel
        {

            #region プロパティ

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
            /// システム日付(yyyyMMdd)
            /// </summary>
            public string SYSTEM_DATE { get; set; }

            /// <summary>
            /// 選択行
            /// </summary>
            public string SELECT_ROWNUM { get; set; }

            /// <summary>
            /// 選択行
            /// </summary>
            public string SELECT_ROWIDX { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 今年度
            /// </summary>
            public string CurrentYear { get; set; }

            /// <summary>
            /// 予算単位(パラメータ受取り用)
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位名称(パラメータ受取り用)
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// 検索結果件数
            /// </summary>
            public int RESULT_COUNT { get; set; }

            /// <summary>
            /// ユーザID
            /// </summary>
            public string MBR_UID { get; set; }

            /// <summary>
            /// 検索されたユーザID
            /// </summary>
            public string SEARCHED_USER_ID { get; set; }

            /// <summary>
            /// ユーザコード
            /// </summary>
            public string MBR_CODE { get; set; }

            /// <summary>
            /// ユーザ名
            /// </summary>
            public string USER_NAME { get; set; }

            /// <summary>
            /// ユーザ名
            /// </summary>
            public string MBR_NAME { get; set; }

            /// <summary>
            /// 部門コード
            /// </summary>
            public string DEP_CODE { get; set; }

            /// <summary>
            /// 部門名称
            /// </summary>
            public string DEP_NAME { get; set; }


            /// <summary>
            /// 有効期限内
            /// </summary>
            public bool VALID { get; set; }

            /// <summary>
            /// 無効期限内
            /// </summary>
            public bool INVALID { get; set; }

            /// <summary>
            /// 更新ID
            /// </summary>
            public string UPDATE_ID { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0501Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 削除対象リスト
            /// Item1:ユーザID、Item2:予算単位（オリジナル）、Item3:LOCK_DATE、Item4:LOCK_TIME
            /// </summary>
            public List<Tuple<string, string, string, string>> REMOVE_BUDGET_UM { get; set; }

            /// <summary>行番号</summary>
            public ResultColumn ROWNUM { get; set; }

            /// <summary>行キー</summary>
            public ResultColumn ROWKEY { get; set; }

            /// <summary>選択チェックボックス</summary>
            public ResultColumn CHECKED { get; set; }

            /// <summary>ユーザID</summary>
            public ResultColumn USER_ID { get; set; }

            /// <summary>ユーザID(変更前) </summary>
            public ResultColumn ORIGINAL_USER_ID { get; set; }

            /// <summary>個人UID</summary>
            public ResultColumn MBR_UID { get; set; }

            /// <summary>個人CODE</summary>
            public ResultColumn MBR_CODE { get; set; }

            /// <summary>行Index</summary>
            public ResultColumn ROWIDX { get; set; }

            /// <summary>氏名</summary>
            public ResultColumn MBR_NAME { get; set; }

            /// <summary>ユーザ検索ボタン</summary>
            public ResultColumn ROWIDX_BUTTON { get; set; }

            /// <summary>部署UID</summary>
            public ResultColumn DEP_UID { get; set; }

            /// <summary>部署CODE</summary>
            public ResultColumn DEP_CODE { get; set; }

            /// <summary>部署名</summary>
            public ResultColumn DEP_NAME { get; set; }

            /// <summary>予算単位(変更前) </summary>
            public ResultColumn ORIGINAL_BUDGET_UM { get; set; }

            /// <summary>予算単位 </summary>
            public ResultColumn BUDGET_UM { get; set; }

            /// <summary>予算単位ボタン</summary>
            public ResultColumn ROWNUM_BUTTON { get; set; }

            /// <summary>予算単位番号 </summary>
            public ResultColumn BUDGET_NAME { get; set; }

            /// <summary>有効開始日 </summary>
            public ResultColumn EFFBEG_DATE { get; set; }

            /// <summary>有効終了日 </summary>
            public ResultColumn EFFEND_DATE { get; set; }

            /// <summary>有効</summary>
            public ResultColumn ENABLED { get; set; }

            /// <summary>更新可 </summary>
            public ResultColumn CHECKED_UPDATE_FLAG { get; set; }

            /// <summary>タイムスタンプ日付</summary>
            public ResultColumn LOCK_DATE { get; set; }

            /// <summary>タイムスタンプ時刻 </summary>
            public ResultColumn LOCK_TIME { get; set; }

            /// <summary>C:追加</summary>
            public ResultColumn ACTION_CD { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0501Result()
            {
                // 削除対象リストを初期化
                REMOVE_BUDGET_UM = new List<Tuple<string, string, string, string>>();
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                // 項目名を設定
                this.MBR_CODE.Title = "ユーザコード";
                this.MBR_NAME.Title = "ユーザ名称";
                this.ROWIDX_BUTTON.Title = string.Empty;
                this.DEP_NAME.Title = "部門名称";
                this.BUDGET_UM.Title = "予算単位";
                this.ROWNUM_BUTTON.Title = string.Empty;
                this.BUDGET_NAME.Title = "予算単位名称";
                this.EFFBEG_DATE.Title = "有効開始日";
                this.EFFEND_DATE.Title = "有効終了日";
                this.ENABLED.Title = "有効";
                this.CHECKED_UPDATE_FLAG.Title = "更新可";
                //列タイプを設定
                this.MBR_UID.ReadOnly = true;
                this.MBR_CODE.ReadOnly = true;
                this.MBR_NAME.ReadOnly = true;
                this.DEP_UID.ReadOnly = true;
                this.DEP_CODE.ReadOnly = true;
                this.DEP_NAME.ReadOnly = true;
                this.BUDGET_UM.ReadOnly = true;
                this.BUDGET_NAME.ReadOnly = true;
                this.EFFBEG_DATE.CanEdit = true;
                this.EFFEND_DATE.CanEdit = true;
                this.ENABLED.ReadOnly = true;
                this.ROWIDX_BUTTON.Type = ResultColumn.TYPE.BUTTON;
                this.ROWNUM_BUTTON.Type = ResultColumn.TYPE.BUTTON;
                this.CHECKED_UPDATE_FLAG.Type = ResultColumn.TYPE.CHECKBOX;
                this.EFFBEG_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.EFFEND_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                // 列幅
                this.MBR_NAME.Width = 70;
                this.ROWIDX_BUTTON.Width = 15;
                this.DEP_NAME.Width = 180;
                this.BUDGET_UM.Width = 40;
                this.ROWNUM_BUTTON.Width = 15;
                this.BUDGET_NAME.Width = 160;
                this.ENABLED.Width = 40;
                this.CHECKED_UPDATE_FLAG.Width = 40;
                this.EFFBEG_DATE.Width = 80;
                this.EFFEND_DATE.Width = 80;
                // 横位置
                this.ROWIDX_BUTTON.Align = ResultColumn.ALIGN.CENTER;
                this.MBR_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.DEP_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.BUDGET_UM.Align = ResultColumn.ALIGN.CENTER;
                this.ROWNUM_BUTTON.Align = ResultColumn.ALIGN.CENTER;
                this.BUDGET_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.EFFBEG_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.EFFEND_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.ENABLED.Align = ResultColumn.ALIGN.CENTER;
                this.CHECKED_UPDATE_FLAG.Align = ResultColumn.ALIGN.CENTER;
                // 非表示項目
                this.ROWNUM.Visible = false;
                this.ROWKEY.Visible = false;
                this.CHECKED.Visible = false;
                this.ROWIDX.Visible = false;
                this.USER_ID.Visible = false;
                this.ORIGINAL_USER_ID.Visible = false;
                this.MBR_UID.Visible = false;
                this.MBR_CODE.Visible = false;
                this.DEP_UID.Visible = false;
                this.DEP_CODE.Visible = false;
                this.USER_ID.Visible = false;
                this.ORIGINAL_BUDGET_UM.Visible = false;
                this.LOCK_DATE.Visible = false;
                this.LOCK_TIME.Visible = false;
                this.ACTION_CD.Visible = false;
                // 設定項目に非表示
                this.USER_ID.VisibleForSetUp = false;
                this.MBR_UID.VisibleForSetUp = false;
                this.MBR_CODE.VisibleForSetUp = false;
                this.DEP_UID.VisibleForSetUp = false;
                this.DEP_CODE.VisibleForSetUp = false;
                this.CHECKED.VisibleForSetUp = false;
                this.ROWKEY.VisibleForSetUp = false;
                this.ROWNUM.VisibleForSetUp = false;
                this.ROWIDX.VisibleForSetUp = false;
                this.ROWIDX_BUTTON.VisibleForSetUp = false;
                this.ROWNUM_BUTTON.VisibleForSetUp = false;
                this.ORIGINAL_USER_ID.VisibleForSetUp = false;
                this.ORIGINAL_BUDGET_UM.VisibleForSetUp = false;
                this.LOCK_DATE.VisibleForSetUp = false;
                this.LOCK_TIME.VisibleForSetUp = false;
                this.ACTION_CD.VisibleForSetUp = false;
            }

            #endregion

            #region メソッド

            /// <summary>
            /// カラムモデルをリストで返却する
            /// </summary>
            /// <returns></returns>
            public override List<ResultColumn> GetColumnList()
            {
                // ※プロパティの定義したResultColumnをリスト化する。明示的に配列順序を設定する場合は独自のリストを返却してください。
                return base.GetColumnList();
            }

            #endregion

        }

        /// <summary>
        /// グリッド編集モデル
        /// </summary>
        public class L0501GridEdit : GridEditModel
        {

            #region プロパティ

            /// <summary>
            /// レコード番号
            /// </summary>
            public string ROWNUM { get; set; }

            /// <summary>
            /// レコード番号
            /// </summary>
            public string ROWIDX { get; set; }

            /// <summary>
            /// ユーザID 
            /// </summary>
            public string USER_ID { get; set; }

            /// <summary>
            /// ユーザID(オリジナル)
            /// </summary>
            public string ORIGINAL_USER_ID { get; set; }

            /// <summary>
            /// 選択チェックボックス
            /// </summary>
            public string CHECKED { get; set; }

            /// <summary>
            /// 個人UID 
            /// </summary>
            public string MBR_UID { get; set; }

            /// <summary>
            /// 個人CODE 
            /// </summary>
            public string MBR_CODE { get; set; }

            /// <summary>
            /// 行選択（ユーザ）ボタン
            /// </summary>
            public string ROWIDX_BUTTON { get; set; }

            /// <summary>
            /// 氏名 
            /// </summary>
            public string MBR_NAME { get; set; }

            /// <summary>
            /// 部署UID 
            /// </summary>
            public string DEP_UID { get; set; }

            /// <summary>
            /// 部署CODE 
            /// </summary>
            public string DEP_CODE { get; set; }

            /// <summary>
            /// 部署名 
            /// </summary>
            public string DEP_NAME { get; set; }

            /// <summary>
            /// 予算単位(オリジナル)
            /// </summary>
            public string ORIGINAL_BUDGET_UM { get; set; }

            /// <summary>
            /// 予算単位 
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 行選択（予算単位）ボタン
            /// </summary>
            public string ROWNUM_BUTTON { get; set; }

            /// <summary>
            /// 予算単位番号 
            /// </summary>
            public string BUDGET_NAME { get; set; }

            /// <summary>
            /// 有効開始日 
            /// </summary>
            public string EFFBEG_DATE { get; set; }

            /// <summary>
            /// 有効終了日 
            /// </summary>
            public string EFFEND_DATE { get; set; }

            /// <summary>
            /// 有効
            /// </summary>
            public string ENABLED { get; set; }

            /// <summary>
            /// 更新可 
            /// </summary>
            public string CHECKED_UPDATE_FLAG { get; set; }

            /// <summary>
            /// アクションコード
            /// </summary>
            public string ACTION_CD { get; set; }

            #endregion

        }

        #endregion

    }
}