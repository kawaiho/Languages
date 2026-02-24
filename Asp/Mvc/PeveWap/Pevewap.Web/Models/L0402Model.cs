using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0402Model
    /// </summary>
    public class L0402Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0402Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0402Result Result { get; set; }

        /// <summary>
        /// 検索結果（連携出力用）
        /// </summary>
        public L0402OutResult OutResult { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0402Model()
        {
            this.Query = new L0402Query();
            this.Result = new L0402Result();
            this.OutResult = new L0402OutResult();
            this.SelectedKeys = new List<string>();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0402Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 検索画面処理対象項目
            /// </summary>
            public string TARGET { get; set; }

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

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
            /// 処理用固定資産管理キー
            /// </summary>
            public string SetAssetsKey { get; set; }

            /// <summary>
            /// 処理用固定資産番号
            /// </summary>
            public string SetAssetsNo
            {
                get
                {
                    if (SetAssetsKey.Length > SystemConst.ASSETS_CODE.REV_SIZE)
                        return SetAssetsKey.Substring(0, SetAssetsKey.Length - SystemConst.ASSETS_CODE.REV_SIZE);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// 処理用枝番
            /// </summary>
            public string SetRevision
            {
                get
                {
                    if (SetAssetsKey.Length > SystemConst.ASSETS_CODE.REV_SIZE)
                        return SetAssetsKey.Substring(SetAssetsKey.Length - SystemConst.ASSETS_CODE.REV_SIZE, SystemConst.ASSETS_CODE.REV_SIZE);
                    else
                        return string.Empty;
                }
            }

            /// <summary>
            /// 期間指定
            /// </summary>
            public string PERIOD_SPECIFIED { get; set; }

            /// <summary>
            /// 管理者権限
            /// </summary>
            public bool IsAdmin { get; set; }

            /// <summary>
            /// 参照権限
            /// </summary>
            public bool RefAuth { get; set; }

            /// <summary>
            /// 参照可能予算単位
            /// </summary>
            public string[] RefBudget { get; set; }

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 固定資産番号検索方法
            /// </summary>
            public string ASSETS_NO_SRCH_METHOD { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// 経費
            /// </summary>
            public bool EXPENSES_FLAG { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

            /// <summary>
            /// 作成元
            /// </summary>
            public string ASSETS_SRC { get; set; }

            /// <summary>
            /// 会計登録 済
            /// </summary>
            public bool KAIKEI_ADD_FLAG_DONE { get; set; }

            /// <summary>
            /// 会計登録 未
            /// </summary>
            public bool KAIKEI_ADD_FLAG_NOYET { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 固定資産名検索方法
            /// </summary>
            public string ASSETS_NAME_SRCH_METHOD { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public string REMARKS { get; set; }

            /// <summary>
            /// 備考検索方法
            /// </summary>
            public string REMARKS_SRCH_METHOD { get; set; }

            /// <summary>
            /// 償却予定期間開始
            /// </summary>
            public string REPAY_EXPECTED_FROM { get; set; }

            /// <summary>
            /// 償却予定期間終了
            /// </summary>
            public string REPAY_EXPECTED_TO { get; set; }

            /// <summary>
            /// 償却期間開始
            /// </summary>
            public string REPAY_FROM { get; set; }

            /// <summary>
            /// 償却期間終了
            /// </summary>
            public string REPAY_TO { get; set; }

            /// <summary>
            /// 計画部門
            /// </summary>
            public string PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名称
            /// </summary>
            public string PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理部門
            /// </summary>
            public string BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名称
            /// </summary>
            public string BUMON_NAME { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public string MODEL_NUMBER { get; set; }

            /// 機番検索方法
            /// </summary>
            public string MODEL_NUMBER_SRCH_METHOD { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議名称
            /// </summary>
            public string APPROVAL_NAME { get; set; }

            /// <summary>
            /// 伝票番号
            /// </summary>
            public string PO_NUM { get; set; }

            /// <summary>
            /// ファイル出力処理実行
            /// </summary>
            public bool F_FILE_OUT { get; set; }

            /// <summary>
            /// 予算単位
            /// </summary>
            public string BUDGET_UM { get; set; }

            /// <summary>
            /// 稟議決裁番号（改造登録用）
            /// </summary>
            public string RE_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番（改造登録用）
            /// </summary>
            public string RE_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議名称（改造登録用）
            /// </summary>
            public string RE_APPROVAL_NAME { get; set; }

            /// <summary>
            /// アップロードファイル
            /// </summary>
            public string FILE_NAME { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0402Query()
            {
                //ファイル出力処理実行
                F_FILE_OUT = false;
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0402Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// ステータス名
            /// [STATUS_NAME]
            /// </summary>
            public ResultColumn STATUS_NAME { get; set; }

            /// <summary>
            /// 連携ファイル出力日時
            /// [C_L210D.FILE_OUT_DATE]
            /// </summary>
            public ResultColumn L201_FILE_OUT_DATE { get; set; }

            /// <summary>
            /// 固定資産作成元
            /// [ASSETS_SRC_NAME]
            /// </summary>
            public ResultColumn ASSETS_SRC_NAME { get; set; }

            /// <summary>
            /// 固定資産番号
            /// [C_L210D.ASSETS_NO]
            /// </summary>
            public ResultColumn L210_ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// [C_L210D.REVISION]
            /// </summary>
            public ResultColumn L210_REVISION { get; set; }

            /// <summary>
            /// 固定資産名称
            /// [C_L210D.ASSETS_NAME]
            /// </summary>
            public ResultColumn L210_ASSETS_NAME { get; set; }

            /// <summary>
            /// 金額
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L210_AMOUNT { get; set; }

            /// <summary>
            /// 経費
            /// [C_L210D.EXPENSES_FLAG]
            /// </summary>
            public ResultColumn EXPENSES_FLAG { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// [C_L210D.APPROVAL_NO]
            /// </summary>
            public ResultColumn L210_APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// [C_L210D.APPROVAL_BNO]
            /// </summary>
            public ResultColumn L210_APPROVAL_BNO { get; set; }

            /// <summary>
            /// 稟議決裁名称
            /// [C_L206D.SUBJECT_NAME]
            /// </summary>
            public ResultColumn L206_SUBJECT_NAME { get; set; }

            /// <summary>
            /// 機番
            /// [C_L210D.MODEL_NUMBER]
            /// </summary>
            public ResultColumn L210_MODEL_NUMBER { get; set; }

            /// <summary>
            /// 計画部門コード
            /// [C_L210D.PLAN_BUMON_CODE]
            /// </summary>
            public ResultColumn L210_PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名称
            /// [C_L210D.PLAN_BUMON_NAME]
            /// </summary>
            public ResultColumn L210_PLAN_BUMON_NAME { get; set; }

            /// <summary>
            /// 管理部門コード
            /// [C_L210D.BUMON_CODE]
            /// </summary>
            public ResultColumn L210_BUMON_CODE { get; set; }

            /// <summary>
            /// 管理部門名称
            /// [C_L210D.BUMON_NAME]
            /// </summary>
            public ResultColumn L210_BUMON_NAME { get; set; }

            /// <summary>
            /// 事務所名
            /// [L00023.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn OFFICE_NAME { get; set; }

            /// <summary>
            /// 補助金区分名
            /// [L00024.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn SUBSIDY_NAME { get; set; }

            /// <summary>
            /// 償却開始予定日
            /// [C_L210D.REPAY_EXPECTED_DATE]
            /// </summary>
            public ResultColumn L210_REPAY_EXPECTED_DATE { get; set; }

            /// <summary>
            /// 償却開始日
            /// [C_L210D.REPAY_DATE]
            /// </summary>
            public ResultColumn L210_REPAY_DATE { get; set; }

            /// <summary>
            /// 用途種類大分類名
            /// [L00027.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn LARGE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類中分類名
            /// [L00028.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn MIDDLE_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途種類小分類名
            /// [L00029.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn SMALL_CLASS_NAME { get; set; }

            /// <summary>
            /// 用途内訳名
            /// [L00025.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn ASSETS_USE_DTL_NAME { get; set; }

            /// <summary>
            /// 固定資産勘定科目名
            /// [L00026.DIV_DTL_NO_NAME]
            /// </summary>
            public ResultColumn ASSETS_ACCOUNT_NAME { get; set; }

            /// <summary>
            /// 仕入先名
            /// [VEN_LOC.NAME]
            /// </summary>
            public ResultColumn VENDOR_NAME { get; set; }

            /// <summary>
            /// 部門承認日
            /// [C_L210D.BUMON_APPR_DATE]
            /// </summary>
            public ResultColumn L210_BUMON_APPR_DATE { get; set; }

            /// <summary>
            /// 部門承認者
            /// [V_US_MEMBER_M_A.MBR_NAME]
            /// </summary>
            public ResultColumn BUMON_APPR_USER_NAME { get; set; }

            /// <summary>
            /// 経理承認者
            /// [V_US_MEMBER_M_A.MBR_NAME]
            /// </summary>
            public ResultColumn KEIRI_APPR_USER_NAME { get; set; }

            /// <summary>
            /// 備考
            /// [C_L210D.REMARKS]
            /// </summary>
            public ResultColumn L210_REMARKS { get; set; }

            /// <summary>
            /// ステータス
            /// [C_L210D.STATUS]
            /// </summary>
            public ResultColumn L201_STATUS { get; set; }

            /// <summary>
            /// 固定資産番号別最新版数
            /// [C_L210D_MR.M_REVISION]
            /// </summary>
            public ResultColumn M_REVISION { get; set; }

            /// <summary>
            /// リンク用引数パラメータ（固定資産番号＋版数）
            /// </summary>
            public ResultColumn ASSETS_NO_LINK1 { get; set; }

            public ResultColumn ASSETS_NO_LINK2 { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0402Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.STATUS_NAME.Title = "ステータス";
                this.L201_FILE_OUT_DATE.Title = "連携ファイル出力日時";
                this.ASSETS_SRC_NAME.Title = "作成元";
                this.L210_ASSETS_NO.Title = "固定資産番号";
                this.L210_REVISION.Title = "版数";
                this.L210_ASSETS_NAME.Title = "固定資産名";
                this.L210_AMOUNT.Title = "金額";
                this.EXPENSES_FLAG.Title = "経費";
                this.L210_APPROVAL_NO.Title = "稟議決裁番号";
                this.L210_APPROVAL_BNO.Title = "枝番";
                this.L206_SUBJECT_NAME.Title = "稟議決裁名";
                this.L210_MODEL_NUMBER.Title = "機番";
                this.L210_PLAN_BUMON_CODE.Title = "計画部門";
                this.L210_PLAN_BUMON_NAME.Title = "計画部門名";
                this.L210_BUMON_CODE.Title = "管理部門";
                this.L210_BUMON_NAME.Title = "管理部門名";
                this.OFFICE_NAME.Title = "事務所名";
                this.SUBSIDY_NAME.Title = "補助金区分名";
                this.L210_REPAY_EXPECTED_DATE.Title = "償却予定日";
                this.L210_REPAY_DATE.Title = "償却開始日";
                this.LARGE_CLASS_NAME.Title = "用途種類大分類";
                this.MIDDLE_CLASS_NAME.Title = "用途種類中分類";
                this.SMALL_CLASS_NAME.Title = "用途種類小分類";
                this.ASSETS_USE_DTL_NAME.Title = "用途内訳名";
                this.ASSETS_ACCOUNT_NAME.Title = "固定資産勘定科目";
                this.VENDOR_NAME.Title = "代表取引先";
                this.L210_BUMON_APPR_DATE.Title = "部門承認日";
                this.BUMON_APPR_USER_NAME.Title = "部門承認者";
                this.L210_REMARKS.Title = "備考";
                // 列の非表示
                this.L201_STATUS.Visible = false;
                this.M_REVISION.Visible = false;
                this.ASSETS_NO_LINK1.Visible = false;
                this.ASSETS_NO_LINK2.Visible = false;
                this.KEIRI_APPR_USER_NAME.Visible = false;
                //項目選択対象外
                this.L201_STATUS.VisibleForSetUp = false;
                this.M_REVISION.VisibleForSetUp = false;
                this.ASSETS_NO_LINK1.VisibleForSetUp = false;
                this.ASSETS_NO_LINK2.VisibleForSetUp = false;
                this.KEIRI_APPR_USER_NAME.VisibleForSetUp = false;
                //表示位置
                this.L201_FILE_OUT_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.ASSETS_SRC_NAME.Align = ResultColumn.ALIGN.CENTER;
                this.L210_ASSETS_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REVISION.Align = ResultColumn.ALIGN.CENTER;
                this.EXPENSES_FLAG.Align = ResultColumn.ALIGN.CENTER;
                this.L210_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.L210_MODEL_NUMBER.Align = ResultColumn.ALIGN.CENTER;
                this.L210_PLAN_BUMON_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_BUMON_CODE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REPAY_EXPECTED_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_REPAY_DATE.Align = ResultColumn.ALIGN.CENTER;
                this.L210_BUMON_APPR_DATE.Align = ResultColumn.ALIGN.CENTER;
                //列タイプを設定
                this.L210_AMOUNT.Type = ResultColumn.TYPE.CURRENCY;
                this.L210_REPAY_EXPECTED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L210_REPAY_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                this.L210_BUMON_APPR_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //リンクキーの設定
                this.L210_ASSETS_NO.LinkKey = this.ASSETS_NO_LINK1.Name;
                this.L210_AMOUNT.LinkKey = this.ASSETS_NO_LINK2.Name;
                //ソートキーの設定
                this.STATUS_NAME.SorkKey = "STATUS_NAME";
                this.L210_ASSETS_NO.SorkKey = "L210_ASSETS_NO";
                this.L210_ASSETS_NAME.SorkKey = "L210_ASSETS_NAME";
                this.L210_APPROVAL_NO.SorkKey = "L210_APPROVAL_NO";
                this.L210_PLAN_BUMON_CODE.SorkKey = "L210_PLAN_BUMON_CODE";
                this.L210_BUMON_CODE.SorkKey = "L210_BUMON_CODE";
            }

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
        /// 検索結果
        /// </summary>
        public class L0402OutResult : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 会社コード
            /// [C_L210D.CCN]
            /// </summary>
            public ResultColumn L201_CCN { get; set; }

            /// <summary>
            /// 承認者コード
            /// [C_L210D.KEIRI_APPR_USER]
            /// </summary>
            public ResultColumn L201_KEIRI_APPR_USER { get; set; }

            /// <summary>
            /// 入力区分
            /// [REVISION_TYPE]
            /// </summary>
            public ResultColumn REVISION_TYPE { get; set; }

            /// <summary>
            /// ファイル出力有無
            /// </summary>
            public ResultColumn IS_FILE_OUT { get; set; }

            /// <summary>
            /// 資産番号採番グループコード
            /// </summary>
            public ResultColumn C001 { get; set; }

            /// <summary>
            /// 資産番号
            /// [C_L210D.ASSETS_NO]
            /// </summary>
            public ResultColumn L201_ASSETS_NO { get; set; }

            /// <summary>
            /// 資産枝番
            /// [C_L210D.REVISION]
            /// </summary>
            public ResultColumn L201_REVISION { get; set; }

            /// <summary>
            /// 管理部門コード
            /// [C_L210D.BUMON_CODE]
            /// </summary>
            public ResultColumn L201_BUMON_CODE { get; set; }

            /// <summary>
            /// コストセンタコード(抽出コード２)
            /// </summary>
            public ResultColumn C002 { get; set; }

            /// <summary>
            /// 工程コード(抽出コード３)
            /// </summary>
            public ResultColumn C003 { get; set; }

            /// <summary>
            /// 取得日付
            /// [REPAY_DATE_GET]
            /// </summary>
            public ResultColumn REPAY_DATE_GET { get; set; }

            /// <summary>
            /// 用途種類コード
            /// [CLASS_CODE]
            /// </summary>
            public ResultColumn CLASS_CODE { get; set; }

            /// <summary>
            /// 用途内訳
            /// [C_L210D.ASSETS_USE_DTL_CODE]
            /// </summary>
            public ResultColumn L201_ASSETS_USE_DTL_CODE { get; set; }

            /// <summary>
            /// 新規取得価額
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L201_AMOUNT_NEW { get; set; }

            /// <summary>
            /// 取得価額(税務会計)
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L201_AMOUNT_ZK { get; set; }

            /// <summary>
            /// 取得価額(償却資産税申告)
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L201_AMOUNT_SS { get; set; }

            /// <summary>
            /// 取得価額(企業会計)
            /// [C_L210D.AMOUNT]
            /// </summary>
            public ResultColumn L201_AMOUNT_KK { get; set; }

            /// <summary>
            /// 取得価額(その他)
            /// [C_L210D.ASSETS_NO]
            /// </summary>
            public ResultColumn L201_AMOUNT_S { get; set; }

            /// <summary>
            /// 公正価値
            /// </summary>
            public ResultColumn C004 { get; set; }

            /// <summary>
            /// 償却達成帳簿価額(企業会計)
            /// </summary>
            public ResultColumn C005 { get; set; }

            /// <summary>
            /// 償却達成帳簿価額(その他)
            /// </summary>
            public ResultColumn C006 { get; set; }

            /// <summary>
            /// 残存価額(企業会計)
            /// </summary>
            public ResultColumn C007 { get; set; }

            /// <summary>
            /// 残存価額(その他)
            /// </summary>
            public ResultColumn C008 { get; set; }

            /// <summary>
            /// 品名１
            /// [C_L210D.ASSETS_SHORT_NAME]
            /// </summary>
            public ResultColumn L201_ASSETS_SHORT_NAME { get; set; }

            /// <summary>
            /// 品名２
            /// [C_L210D.ASSETS_NAME]
            /// </summary>
            public ResultColumn L201_ASSETS_NAME { get; set; }

            /// <summary>
            /// 型番
            /// </summary>
            public ResultColumn C009 { get; set; }

            /// <summary>
            /// 取得製番
            /// [KEY_CODE]
            /// </summary>
            public ResultColumn KEY_CODE { get; set; }

            /// <summary>
            /// 事業所コード
            /// [C_L210D.OFFICE_CODE]
            /// </summary>
            public ResultColumn L201_OFFICE_CODE { get; set; }

            /// <summary>
            /// 建屋コード(抽出コード４)
            /// </summary>
            public ResultColumn C010 { get; set; }

            /// <summary>
            /// 償却資産税申告 区分
            /// </summary>
            public ResultColumn C011 { get; set; }

            /// <summary>
            /// 特例番号
            /// </summary>
            public ResultColumn C012 { get; set; }

            /// <summary>
            /// 増加償却番号 (税務会計)
            /// </summary>
            public ResultColumn C013 { get; set; }

            /// <summary>
            /// 増加償却番号 (企業会計)
            /// </summary>
            public ResultColumn C014 { get; set; }

            /// <summary>
            /// 増加償却番号 (その他)
            /// </summary>
            public ResultColumn C015 { get; set; }

            /// <summary>
            /// 特別償却番号 (税務会計)
            /// </summary>
            public ResultColumn C016 { get; set; }

            /// <summary>
            /// 特別償却番号 (企業会計)
            /// </summary>
            public ResultColumn C017 { get; set; }

            /// <summary>
            /// 特別償却番号 (その他)
            /// </summary>
            public ResultColumn C018 { get; set; }

            /// <summary>
            /// 割増償却番号 (税務会計)
            /// </summary>
            public ResultColumn C019 { get; set; }

            /// <summary>
            /// 割増償却番号 (企業会計)
            /// </summary>
            public ResultColumn C020 { get; set; }

            /// <summary>
            /// 割増償却番号 (その他)
            /// </summary>
            public ResultColumn C021 { get; set; }

            /// <summary>
            /// 品目コード (抽出コード１)
            /// </summary>
            public ResultColumn C022 { get; set; }

            /// <summary>
            /// 配賦コード (税務会計)
            /// </summary>
            public ResultColumn C023 { get; set; }

            /// <summary>
            /// 配賦コード (企業会計)
            /// </summary>
            public ResultColumn C024 { get; set; }

            /// <summary>
            /// 配賦コード (その他)
            /// </summary>
            public ResultColumn C025 { get; set; }

            /// <summary>
            /// 資産画像ファイル名
            /// </summary>
            public ResultColumn C026 { get; set; }

            /// <summary>
            /// 償却達成帳簿価額 (税務会計)
            /// </summary>
            public ResultColumn C027 { get; set; }

            /// <summary>
            /// 残存価額 (税務会計)
            /// </summary>
            public ResultColumn C028 { get; set; }

            /// <summary>
            /// リース期間 (税務)
            /// </summary>
            public ResultColumn C029 { get; set; }

            /// <summary>
            /// リース期間 (企業)
            /// </summary>
            public ResultColumn C030 { get; set; }

            /// <summary>
            /// リース期間 (その他)
            /// </summary>
            public ResultColumn C031 { get; set; }

            /// <summary>
            /// 残価保証額 (税務)
            /// </summary>
            public ResultColumn C032 { get; set; }

            /// <summary>
            /// 残価保証額 (企業)
            /// </summary>
            public ResultColumn C033 { get; set; }

            /// <summary>
            /// 残価保証額 (その他)
            /// </summary>
            public ResultColumn C034 { get; set; }

            /// <summary>
            /// 摘要
            /// </summary>
            public ResultColumn C035 { get; set; }

            /// <summary>
            /// ユーザ開放域
            /// </summary>
            public ResultColumn C036 { get; set; }

            /// <summary>
            /// 稼動日付
            /// </summary>
            public ResultColumn C037 { get; set; }

            /// <summary>
            /// 単価
            /// </summary>
            public ResultColumn C038 { get; set; }

            /// <summary>
            /// 数量
            /// </summary>
            public ResultColumn C039 { get; set; }

            /// <summary>
            /// 購入先コード
            /// </summary>
            public ResultColumn C040 { get; set; }

            /// <summary>
            /// 管理者コード
            /// </summary>
            public ResultColumn C041 { get; set; }

            /// <summary>
            /// 増加用摘要
            /// </summary>
            public ResultColumn C042 { get; set; }

            /// <summary>
            /// 申告先コード
            /// </summary>
            public ResultColumn C043 { get; set; }

            /// <summary>
            /// 増加事由
            /// </summary>
            public ResultColumn C044 { get; set; }

            /// <summary>
            /// 勘定科目
            /// </summary>
            public ResultColumn ACCOUNT_CODE_6DIGITS { get; set; }

            /// <summary>
            /// 資産種類区分
            /// </summary>
            public ResultColumn C046 { get; set; }

            /// <summary>
            /// 抽出コード５
            /// [C_L210D.SUBSIDY_CODE]
            /// </summary>
            public ResultColumn L201_SUBSIDY_CODE { get; set; }

            /// <summary>
            /// 抽出コード６
            /// [C_L210D.MAIN_VENDOR_CODE]
            /// </summary>
            public ResultColumn L201_MAIN_VENDOR_CODE { get; set; }

            /// <summary>
            /// 抽出コード７
            /// </summary>
            public ResultColumn C047 { get; set; }

            /// <summary>
            /// 抽出コード８
            /// [C_L210D.ASSETS_ACCOUNT_CODE]
            /// </summary>
            public ResultColumn L201_ASSETS_ACCOUNT_CODE { get; set; }

            /// <summary>
            /// 抽出コード９
            /// [C_L210D.MODEL_NUMBER]
            /// </summary>
            public ResultColumn L201_MODEL_NUMBER { get; set; }

            /// <summary>
            /// 抽出コード１０
            /// </summary>
            public ResultColumn C048 { get; set; }

            /// <summary>
            /// 抽出コード１１
            /// </summary>
            public ResultColumn C049 { get; set; }

            /// <summary>
            /// 抽出コード１２
            /// </summary>
            public ResultColumn C050 { get; set; }

            /// <summary>
            /// 抽出コード１３
            /// </summary>
            public ResultColumn C051 { get; set; }

            /// <summary>
            /// 抽出コード１４
            /// </summary>
            public ResultColumn C052 { get; set; }

            /// <summary>
            /// 抽出コード１５
            /// </summary>
            public ResultColumn C053 { get; set; }

            /// <summary>
            /// 抽出コード１６
            /// </summary>
            public ResultColumn C054 { get; set; }

            /// <summary>
            /// 抽出コード１７
            /// </summary>
            public ResultColumn C055 { get; set; }

            /// <summary>
            /// 抽出コード１８
            /// </summary>
            public ResultColumn C056 { get; set; }

            /// <summary>
            /// 抽出コード１９
            /// </summary>
            public ResultColumn C057 { get; set; }

            /// <summary>
            /// 抽出コード２０
            /// </summary>
            public ResultColumn C058 { get; set; }

            /// <summary>
            /// 抽出日付１
            /// </summary>
            public ResultColumn C059 { get; set; }

            /// <summary>
            /// 抽出日付２
            /// </summary>
            public ResultColumn C060 { get; set; }

            /// <summary>
            /// 抽出日付３
            /// </summary>
            public ResultColumn C061 { get; set; }

            /// <summary>
            /// 拡張数値１
            /// </summary>
            public ResultColumn C062 { get; set; }

            /// <summary>
            /// 拡張数値２
            /// </summary>
            public ResultColumn C063 { get; set; }

            /// <summary>
            /// 拡張数値３
            /// </summary>
            public ResultColumn C064 { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0402OutResult()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.L201_CCN.Title = "会社コード";
                this.L201_KEIRI_APPR_USER.Title = "承認者コード";
                this.REVISION_TYPE.Title = "入力区分";
                this.L201_ASSETS_NO.Title = "資産番号";
                this.L201_REVISION.Title = "資産枝番";
                this.L201_BUMON_CODE.Title = "管理部門コード";
                this.REPAY_DATE_GET.Title = "取得日付";
                this.CLASS_CODE.Title = "用途種類コード";
                this.L201_ASSETS_USE_DTL_CODE.Title = "用途内訳";
                this.L201_AMOUNT_NEW.Title = "新規取得価額";
                this.L201_AMOUNT_ZK.Title = "取得価額(税務会計)";
                this.L201_AMOUNT_SS.Title = "取得価額(償却資産税申告)";
                this.L201_AMOUNT_KK.Title = "取得価額(企業会計)";
                this.L201_AMOUNT_S.Title = "取得価額(その他)";
                this.L201_ASSETS_SHORT_NAME.Title = "品名１";
                this.L201_ASSETS_NAME.Title = "品名２";
                this.KEY_CODE.Title = "取得製番";
                this.L201_OFFICE_CODE.Title = "事業所コード";
                this.L201_SUBSIDY_CODE.Title = "抽出コード５";
                this.L201_MAIN_VENDOR_CODE.Title = "抽出コード６";
                this.L201_ASSETS_ACCOUNT_CODE.Title = "抽出コード８";
                this.L201_MODEL_NUMBER.Title = "抽出コード９";
                this.ACCOUNT_CODE_6DIGITS.Title = "勘定科目";
                this.C001.Title = "資産番号採番グループコード";
                this.C002.Title = "コストセンタコード(抽出コード２)";
                this.C003.Title = "工程コード(抽出コード３)";
                this.C004.Title = "公正価値";
                this.C005.Title = "償却達成帳簿価額(企業会計)";
                this.C006.Title = "償却達成帳簿価額(その他)";
                this.C007.Title = "残存価額(企業会計)";
                this.C008.Title = "残存価額(その他)";
                this.C009.Title = "型番";
                this.C010.Title = "建屋コード(抽出コード４)";
                this.C011.Title = "償却資産税申告区分";
                this.C012.Title = "特例番号";
                this.C013.Title = "増加償却番号(税務会計)";
                this.C014.Title = "増加償却番号(企業会計)";
                this.C015.Title = "増加償却番号(その他)";
                this.C016.Title = "特別償却番号(税務会計)";
                this.C017.Title = "特別償却番号(企業会計)";
                this.C018.Title = "特別償却番号(その他)";
                this.C019.Title = "割増償却番号(税務会計)";
                this.C020.Title = "割増償却番号(企業会計)";
                this.C021.Title = "割増償却番号(その他)";
                this.C022.Title = "品目コード(抽出コード１)";
                this.C023.Title = "配賦コード(税務会計)";
                this.C024.Title = "配賦コード(企業会計)";
                this.C025.Title = "配賦コード(その他)";
                this.C026.Title = "資産画像ファイル名";
                this.C027.Title = "償却達成帳簿価額(税務会計)";
                this.C028.Title = "残存価額(税務会計)";
                this.C029.Title = "リース期間(税務)";
                this.C030.Title = "リース期間(企業)";
                this.C031.Title = "リース期間(その他)";
                this.C032.Title = "残価保証額(税務)";
                this.C033.Title = "残価保証額(企業)";
                this.C034.Title = "残価保証額(その他)";
                this.C035.Title = "摘要";
                this.C036.Title = "ユーザ開放域";
                this.C037.Title = "稼動日付";
                this.C038.Title = "単価";
                this.C039.Title = "数量";
                this.C040.Title = "購入先コード";
                this.C041.Title = "管理者コード";
                this.C042.Title = "増加用摘要";
                this.C043.Title = "申告先コード";
                this.C044.Title = "増加事由";
                this.C046.Title = "資産種類区分";
                this.C047.Title = "抽出コード７";
                this.C048.Title = "抽出コード１０";
                this.C049.Title = "抽出コード１１";
                this.C050.Title = "抽出コード１２";
                this.C051.Title = "抽出コード１３";
                this.C052.Title = "抽出コード１４";
                this.C053.Title = "抽出コード１５";
                this.C054.Title = "抽出コード１６";
                this.C055.Title = "抽出コード１７";
                this.C056.Title = "抽出コード１８";
                this.C057.Title = "抽出コード１９";
                this.C058.Title = "抽出コード２０";
                this.C059.Title = "抽出日付１";
                this.C060.Title = "抽出日付２";
                this.C061.Title = "抽出日付３";
                this.C062.Title = "拡張数値１";
                this.C063.Title = "拡張数値２";
                this.C064.Title = "拡張数値３";
                //列タイプを設定
                this.L201_AMOUNT_NEW.Type = ResultColumn.TYPE.CURRENCY;
                this.L201_AMOUNT_ZK.Type = ResultColumn.TYPE.CURRENCY;
                this.L201_AMOUNT_SS.Type = ResultColumn.TYPE.CURRENCY;
                this.L201_AMOUNT_KK.Type = ResultColumn.TYPE.CURRENCY;
                this.L201_AMOUNT_S.Type = ResultColumn.TYPE.CURRENCY;
                //非表示項目
                this.IS_FILE_OUT.Visible = false;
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

        #endregion

    }
}
