using System;

namespace Pevewap.Core.Const
{
    /// <summary>
    /// システム定数
    /// </summary>
    public static partial class SystemConst
    {
        /// <summary>
        /// セッションキー
        /// </summary>
        public static class SESSION_KEY
        {
            /// <summary>
            /// SESSION_KEY : ユーザ情報
            /// </summary>
            public const string USER_INFO = "WAP_USER_INFO";

            /// <summary>
            /// SESSION_KEY : メッセージ
            /// </summary>
            public const string MESSAGE = "WAP_MESSAGE";

            /// <summary>
            /// SESSION_KEY : メニュー
            /// </summary>
            public const string SCREEN_MENU = "WAP_SCREEN_MENU";

            /// <summary>
            /// SESSION_KEY : 画面遷移履歴
            /// </summary>
            public const string HISTORY = "WAP_HISTORY";

            /// <summary>
            /// SESSION_KEY : バッチ情報
            /// </summary>
            public const string BATCH_INFO = "WAP_BATCH_INFO";

            /// <summary>
            /// SESSION_KEY : 参照権限
            /// </summary>
            public const string REF_AUTH = "WAP_REF_AUTH";

            /// <summary>
            /// SESSION_KEY : 周期
            /// </summary>
            public const string CYCLE = "WAP_CYCLE";

            /// <summary>
            /// SESSION_KEY : 周期名称
            /// </summary>
            public const string CYCLE_NAME = "WAP_CYCLE_NAME";

            /// <summary>
            /// SESSION_KEY : 管理者権限
            /// </summary>
            public const string IS_ADM = "WAP_IS_ADM";

            /// <summary>
            /// SESSION_KEY : 参照可能予算単位
            /// </summary>
            public const string REF_BUDGET = "WAP_REF_BUDGET";

            /// <summary>
            /// SESSION_KEY : 更新可能予算単位
            /// </summary>
            public const string UPD_BUDGET = "WAP_UPD_BUDGET";

            /// <summary>
            /// SESSION_KEY : 参照可能発注予算単位
            /// </summary>
            public const string REF_ISSUE_BUDGET = "WAP_REF_ISSUE_BUDGET";

            /// <summary>
            /// SESSION_KEY : 更新可能発注予算単位
            /// </summary>
            public const string UPD_ISSUE_BUDGET = "WAP_UPD_ISSUE_BUDGET";

            /// <summary>
            /// SESSION_KEY : 承認可能予算単位
            /// </summary>
            public const string AUT_BUDGET = "WAP_AUT_BUDGET";

            /// <summary>
            /// バッチ実行可能日数
            /// </summary>
            public const string BAT_PRACTICAL_DAYS = "WAP_BAT_PRACTICAL_DAYS";

            /// <summary>
            /// 見積添付ファイル保存先ルートパス
            /// </summary>
            public const string ATTACHED_FILE_ROOT_PATH = "WAP_ATTACHED_FILE_ROOT_PATH";
            
            /// <summary>
            /// 事業計画一覧画面の検索結果
            /// </summary>
            public const string L0101_RESULT = "WAP_L0101_RESULT";

            /// <summary>
            /// 事業計画メンテナンス画面の一覧
            /// </summary>
            public const string L0102_LIST = "WAP_L0102_LIST";

            /// <summary>
            /// 事業計画メンテナンス画面の月別比較一覧
            /// </summary>
            public const string L0102_MONTHLY_LIST = "WAP_L0102_MONTHLY_LIST";

            /// <summary>
            /// 事業計画集計一覧画面の検索結果
            /// </summary>
            public const string L0103_RESULT = "WAP_L0103_RESULT";

            /// <summary>
            /// 稟議決裁照会画面の検索結果
            /// </summary>
            public const string L0202_RESULT = "WAP_L0202_RESULT";

            /// <summary>
            /// 稟議決裁分割画面の検索結果
            /// </summary>
            public const string L0203_RESULT = "WAP_L0203_RESULT";

            /// <summary>
            /// 稟議決裁一覧画面の検索結果
            /// </summary>
            public const string L0204_RESULT = "WAP_L0204_RESULT";

            /// <summary>
            /// オーダ状況一覧画面の検索結果
            /// </summary>
            public const string L0301_RESULT = "WAP_L0301_RESULT";

            /// <summary>
            /// 検収状況照会画面の検索結果
            /// </summary>
            public const string L0302_RESULT = "WAP_L0302_RESULT";

            /// <summary>
            /// 稟議決裁固定資産設定画面の検索結果
            /// </summary>
            public const string L0401_RESULT = "WAP_L0401_RESULT";

            /// <summary>
            /// 固定資産一覧画面の検索結果
            /// </summary>
            public const string L0402_RESULT = "WAP_L0402_RESULT";

            /// <summary>
            /// 固定資産金額内訳画面の検索結果
            /// </summary>
            public const string L0403_RESULT = "WAP_L0403_RESULT";

            /// <summary>
            /// 固定資産設定一括アップロード画面の検索結果
            /// </summary>
            public const string L0404_RESULT = "WAP_L0404_RESULT";

            /// <summary>
            /// 固定資産登録準備の検索結果
            /// </summary>
            public const string L0405_RESULT = "WAP_L0405_RESULT";

            /// <summary>
            /// 固定資産メンテナンス画面の検索結果
            /// </summary>
            public const string L0406_RESULT = "WAP_L0406_RESULT";

            /// <summary>
            /// 処理予算単位設定メンテナンス画面の検索結果
            /// </summary>
            public const string L0501_RESULT = "WAP_L0501_RESULT";

            /// <summary>
            /// 予算単位組替（事業計画）画面の検索結果
            /// </summary>
            public const string L0502_RESULT = "WAP_L0502_RESULT";

            /// <summary>
            /// 予算単位組替（稟議決裁）画面の検索結果
            /// </summary>
            public const string L0503_RESULT = "WAP_L0503_RESULT";

            /// <summary>
            /// 投資予算繰越画面の検索結果
            /// </summary>
            public const string L0601_RESULT = "WAP_L0601_RESULT";

            /// <summary>
            /// 事業計画検索画面の検索結果
            /// </summary>
            public const string L0901_RESULT = "WAP_L0901_RESULT";

            /// <summary>
            /// 予算単位画面の検索結果
            /// </summary>
            public const string L0902_RESULT = "WAP_L0902_RESULT";

            /// <summary>
            /// プロジェクト検索画面の検索結果
            /// </summary>
            public const string L0903_RESULT = "WAP_L0903_RESULT";

            /// <summary>
            /// 稟議決済検索画面の検索結果
            /// </summary>
            public const string L0904_RESULT = "WAP_L0904_RESULT";

            /// <summary>
            /// ユーザ検索画面の検索結果
            /// </summary>
            public const string L0906_RESULT = "WAP_L0906_RESULT";

            /// <summary>
            /// 固定資産検索画面の検索結果
            /// </summary>
            public const string L0905_RESULT = "WAP_L0905_RESULT";

            /// <summary>
            /// 部門検索画面の検索結果
            /// </summary>
            public const string L0907_RESULT = "WAP_L0907_RESULT";

        }
    }
}
