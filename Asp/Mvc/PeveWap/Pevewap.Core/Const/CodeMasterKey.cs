using System;

namespace Pevewap.Core.Const
{
    /// <summary>
    /// システム定数
    /// </summary>
    public static partial class SystemConst
    {
        /// <summary>
        /// 会社コード（規定値）= "PEVE"
        /// </summary>
        public const string CCN_DEFAULT = "PEVE";

        /// <summary>
        /// マスタロケーション（全社）= "ALL"
        /// </summary>
        public const string MAS_LOC_ALL = "ALL";

        /// <summary>
        /// 汎用マスタ[C_X107D]のCODE_KEY1の定義
        /// </summary>
        public static class CODE_KEY1
        {
            /// <summary>
            /// 現在の周期
            /// </summary>
            public const string IBM_CURRENT_CYCLE = "IBM_CURRENT_CYCLE";
            /// <summary>
            /// 管理者権限を持つ部署
            /// </summary>
            public const string IBM_ADMIN_DEP_CODE = "IBM_ADMIN_DEP_CODE";
            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public const string PEVE_PROJECT = "PEVE_PROJECT";
            /// <summary>
            /// バッチ実行可能日数
            /// </summary>
            public const string IBM_BAT_PRACTICAL_DAYS = "IBM_BAT_PRACTICAL_DAYS";
            /// <summary>
            /// 見積添付ファイル保存先ルートパス
            /// </summary>
            public const string IBM_ATTACHED_FILE_ROOT_PATH = "IBM_ATTACHED_FILE_ROOT_PATH";
            /// <summary>
            /// 稟議枠の超過限度についてのページのURL
            /// </summary>
            public const string IBM_APPROVAL_NOTE_URL = "IBM_APPROVAL_NOTE_URL";
            /// <summary>
            /// ログの出力先キー1
            /// </summary>
            /// <remarks>コードキー1</remarks>
            public const string LOG_PATH_KEY1 = "LOG_PATH";
            /// <summary>
            /// ログの出力先キー2
            /// </summary>
            /// <remarks>コードキー2</remarks>
            public const string LOG_PATH_KEY2 = "01";
        }

        /// <summary>
        /// 区分明細マスタ[C_A120D]のDIV_NOの定義
        /// </summary>
        public static class DIV_NO
        {
            /// <summary>
            /// 会社コード
            /// </summary>
            public const string CCN = "CCN";
            /// <summary>
            /// ステータス
            /// </summary>
            public const string STATUS = "L00001";
            /// <summary>
            /// 事業計画種別（プロジェクト種別）
            /// </summary>
            public const string BUSINESS_PLAN_TYPE = "L00002";
            /// <summary>
            /// 完了フラグ
            /// </summary>
            public const string COMP_FLAG = "L00003";
            /// <summary>
            /// 四半期
            /// </summary>
            public const string QUARTER_STRING = "L00004";
            /// <summary>
            /// 稟議種別
            /// </summary>
            public const string APPROVAL_TYPE = "L00005";
            /// <summary>
            /// 予算種別
            /// </summary>
            public const string BUDGET_TYPE = "L00005";
            /// <summary>
            /// 期間延長有無フラグ
            /// </summary>
            public const string EXTEND_FLAG = "L00006";
            /// <summary>
            /// バッチ処理結果
            /// </summary>
            public const string BAT_RESULT = "L00007";
            /// <summary>
            /// バッチ種別
            /// </summary>
            public const string BAT_TYPE = "L00008";
            /// <summary>
            /// 事業計画周期
            /// </summary>
            public const string CYCLE = "L00009";
            /// <summary>
            /// 臨時作成フラグ
            /// </summary>
            public const string EXTRA_FLAG = "L00011";
            /// <summary>
            /// 投資目的大分類
            /// </summary>
            public const string INVEST_PURPOSE_L = "L00012";
            /// <summary>
            /// 投資目的小分類
            /// </summary>
            public const string INVEST_PURPOSE_S = "L00013";
            /// <summary>
            /// 半期
            /// </summary>
            public const string HALFYEAR_STRING = "L00014";
            /// <summary>
            /// 企画区分
            /// </summary>
            public const string PLAN_KB = "L00015";
            /// <summary>
            /// 投資区分
            /// </summary>
            public const string INVEST_KB = "L00016";
            /// <summary>
            /// 部門
            /// </summary>
            public const string DEPARTMENT = "L00017";
            /// <summary>
            /// 参照権限保有役職コード
            /// </summary>
            public const string REF_POST = "L00018";
            /// <summary>
            /// 費目
            /// </summary>
            public const string APPROVAL_ITEM = "L00019";
            /// <summary>
            /// 検収区分
            /// </summary>
            public const string CHECK_CODE = "L00020";
            /// <summary>
            /// システム区分
            /// </summary>
            public const string SYS_CODE = "L00021";
            /// <summary>
            /// 検収状態
            /// </summary>
            public const string CHECKED_FLAG = "L00022";
            /// <summary>
            /// 事業所
            /// </summary>
            public const string OFFICE = "L00023";
            /// <summary>
            /// 補助金区分
            /// </summary>
            public const string SUBSIDY = "L00024";
            /// <summary>
            /// 用途内訳
            /// </summary>
            public const string ASSETS_USE_DTL_CODE = "L00025";
            /// <summary>
            /// 固定資産勘定科目
            /// </summary>
            public const string ASSETS_ACCOUNT = "L00026";
            /// <summary>
            /// 用途種類大分類
            /// </summary>
            public const string LARGE_CLASS_CODE = "L00027";
            /// <summary>
            /// 用途種類中分類
            /// </summary>
            public const string MIDDLE_CLASS_CODE = "L00028";
            /// <summary>
            /// 用途種類小分類
            /// </summary>
            public const string SMALL_CLASS_CODE = "L00029";
            /// <summary>
            /// 用途種類と用途内訳の紐付け
            /// </summary>
            public const string ASSETS_USE_DTL_LINK = "L00030";
            /// <summary>
            /// 固定資産管理台帳の作成元
            /// </summary>
            public const string ASSETS_SRC = "L00031";
            /// <summary>
            /// 状態
            /// </summary>
            public const string STATUS_CODE = "L00032";
            /// <summary>
            /// 事業計画表示金額
            /// </summary>
            public const string DISPLAY_AMT = "L00033";
            /// <summary>
            /// 固定資産ステータス
            /// </summary>
            public const string ASSETS_STATUS = "L00034";

            //
            // 以下のキー項目は区分明細マスタ以外から取得する情報のキー
            //

            /// <summary>
            /// 予算単位
            /// </summary>
            public const string BUDGET_GROUP_NAME = "BUDGET_GROUP_NAME";
            /// <summary>
            /// 事業計画番号
            /// </summary>
            public const string BUSINESS_PLAN_NO = "BUSINESS_PLAN_NO";
            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public const string PROJECT_CODE = "PROJECT_CODE";
            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public const string APPROVAL_NO = "APPROVAL_NO";
            /// <summary>
            /// 事業計画作成年月
            /// </summary>
            public const string BUSINESS_PLAN_YM = "BUSINESS_PLAN_YM";
        }

     }
}