using System;

namespace Pevewap.Core.Const
{
    /// <summary>
    /// システム定数
    /// </summary>
    public static partial class SystemConst
    {
        /// <summary>
        /// システム名
        /// </summary>
        public static string SYSTEM_NAME = "投資予算管理システム";

        /// <summary>
        /// セッションキー接頭辞
        /// </summary>
        public const string SESSION_KEY_PREFIX = "WAP_";

        /// <summary>
        /// 画面ID
        /// </summary>
        public static class SCREEN_ID
        {
            /// <summary>
            /// 投資予算管理メニュー
            /// </summary>
            public const string L0000 = "L0000";
            /// <summary>
            /// 事業計画一覧
            /// </summary>
            public const string L0101 = "L0101";
            /// <summary>
            /// 事業計画メンテナン
            /// </summary>
            public const string L0102 = "L0102";
            /// <summary>
            /// 事業計画集計一覧
            /// </summary>
            public const string L0103 = "L0103";
            /// <summary>
            /// 事業計画内訳
            /// </summary>
            public const string L0104 = "L0104";
            /// <summary>
            /// 事業計画照会
            /// </summary>
            public const string L0201 = "L0201";
            /// <summary>
            /// 稟議決裁照会
            /// </summary>
            public const string L0202 = "L0202";
            /// <summary>
            /// 稟議決裁分割
            /// </summary>
            public const string L0203 = "L0203";
            /// <summary>
            /// 稟議決裁一覧
            /// </summary>
            public const string L0204 = "L0204";
            /// <summary>
            /// オーダ状況一覧
            /// </summary>
            public const string L0301 = "L0301";
            /// <summary>
            /// 検収状況照会
            /// </summary>
            public const string L0302 = "L0302";
            /// <summary>
            /// 稟議決裁固定資産設定
            /// </summary>
            public const string L0401 = "L0401";
            /// <summary>
            /// 固定資産一覧
            /// </summary>
            public const string L0402 = "L0402";
            /// <summary>
            /// 固定資産金額内訳
            /// </summary>
            public const string L0403 = "L0403";
            /// <summary>
            /// 固定資産設定一括アップロード
            /// </summary>
            public const string L0404 = "L0404";
            /// <summary>
            /// 固定資産登録準備
            /// </summary>
            public const string L0405 = "L0405";
            /// <summary>
            /// 固定資産メンテナンス
            /// </summary>
            public const string L0406 = "L0406";
            /// <summary>
            /// 処理予算単位設定メンテナンス
            /// </summary>
            public const string L0501 = "L0501";
            /// <summary>
            /// 予算単位組替(事業計画)
            /// </summary>
            public const string L0502 = "L0502";
            /// <summary>
            /// 予算単位組替(稟議決裁)
            /// </summary>
            public const string L0503 = "L0503";
            /// <summary>
            /// 投資予算繰越
            /// </summary>
            public const string L0601 = "L0601";
            /// <summary>
            /// 事業計画検索ダイアログ
            /// </summary>
            public const string L0901 = "L0901";
            /// <summary>
            /// 予算単位検索ダイアログ
            /// </summary>
            public const string L0902 = "L0902";
            /// <summary>
            /// プロジェクト検索ダイアログ
            /// </summary>
            public const string L0903 = "L0903";
            /// <summary>
            /// 稟議決裁検索ダイアログ
            /// </summary>
            public const string L0904 = "L0904";
            /// <summary>
            /// 固定資産検索ダイアログ
            /// </summary>
            public const string L0905 = "L0905";
            /// <summary>
            /// ユーザ検索ダイアログ
            /// </summary>
            public const string L0906 = "L0906";
            /// <summary>
            /// 部門検索ダイアログ
            /// </summary>
            public const string L0907 = "L0907";
            /// <summary>
            /// テスト用
            /// </summary>
            public const string L9901 = "L9901";
            /// <summary>
            /// テスト用
            /// </summary>
            public const string T0001 = "T0001";
            /// <summary>
            /// 戻る
            /// </summary>
            public const string RETURN = "Return";
            /// <summary>
            /// エラー
            /// </summary>
            public const string ERROR = "Error";
            /// <summary>
            /// セットアップ
            /// </summary>
            public const string SETUP = "Setup";

        }

        /// <summary>
        /// WebConfig 各種キー
        /// </summary>
        public static class WEBCONFIG_KEY
        {
            /// <summary>
            /// キー：アプリケーションのルート名
            /// </summary>
            public const string APP_ROOT_NAME = "App.RootName";

            /// <summary>
            /// ヘッダ部背景色（DBごとに切り替え）
            /// </summary>
            public const string HEADER_COLOR_PREFIX = "Color.{0}";

            /// <summary>
            /// 検索件数　上限値
            /// </summary>
            public const string SEARCH_LIMIT_COUNT = "App.SearchLimitCount";

            /// <summary>
            /// 偽装アカウントユーザ
            /// </summary>
            public const string IMPERSONATE_USER = "ImpersonateUser";

            /// <summary>
            /// 偽装アカウントドメイン
            /// </summary>
            public const string IMPERSONATE_DOMAIN = "ImpersonateDomain";

            /// <summary>
            /// 偽装アカウントパスワード
            /// </summary>
            public const string IMPERSONATE_PASSWORD = "ImpersonatePassword";

            /// <summary>
            /// ダウンロードファイル一時フォルダ
            /// </summary>
            public const string DOWNLOAD_PATH = "DowonloadPath";
        }

        /// <summary>
        /// 共通定数
        /// </summary>
        public static class Common
        {
            /// <summary>
            /// 有無フラグ:On
            /// </summary>
            public const Int16 ON = 1;
            /// <summary>
            /// 有無フラグ:Off
            /// </summary>
            public const Int16 OFF = 0;
        }

        /// <summary>
        /// 承認権限
        /// </summary>
        public static class AUTH_FLAG
        {
            /// <summary>
            /// 承認権限あり
            /// </summary>
            public const string ON = "1";
            /// <summary>
            /// 承認権限なし
            /// </summary>
            public const string OFF = "0";
        }

        /// <summary>
        /// アップロードファイル
        /// </summary>
        public static class UPLOAD_FILE
        {
            /// <summary>
            /// アップロードファイル保存フォルダ
            /// </summary>
            public const string DEFAULT_SAVE_FOLDER = "~/App_Data/upload/";

            /// <summary>
            /// アップロードファイル最大サイズ(バイト)
            /// </summary>
            public const long MAX_FILE_FIZE = 1024000L;
        }

        /// <summary>
        /// ヘッダー部共通ボタン
        /// </summary>
        public static class HEADER_BUTTON
        {
            /// <summary>
            /// 追加ボタン
            /// </summary>
            public const string ADD = "追加";

            /// <summary>
            /// 削除ボタン
            /// </summary>
            public const string DELETE = "削除";

            /// <summary>
            /// 申請ボタン
            /// </summary>
            public const string APPLY = "申請";

            /// <summary>
            /// 申請取消ボタン
            /// </summary>
            public const string APPLY_CANCEL = "申請取消";

            /// <summary>
            /// 部一括承認ボタン
            /// </summary>
            public const string BUMON_ALL_APPROVE = "部一括承認";

            /// <summary>
            /// 承認ボタン
            /// </summary>
            public const string BUMON_APPROVE = "承認";

            /// <summary>
            /// 解除ボタン
            /// </summary>
            public const string BUMON_RELEASE = "解除";

            /// <summary>
            /// K全社承認ボタン
            /// </summary>
            public const string KEIRI_ALL_APPROVE = "K全社承認";

            /// <summary>
            /// K承認ボタン
            /// </summary>
            public const string KEIRI_APPROVE = "K承認";

            /// <summary>
            /// K解除ボタン
            /// </summary>
            public const string KEIRI_RELEASE = "K解除";

            /// <summary>
            /// OKボタン
            /// </summary>
            public const string OK = "OK";

            /// <summary>
            /// 登録ボタン
            /// </summary>
            public const string REGIST = "登録";

            /// <summary>
            /// キャンセルボタン
            /// </summary>
            public const string CANCEL = "キャンセル";

            /// <summary>
            /// 実行ボタン
            /// </summary>
            public const string EXECUTE = "実行";

            /// <summary>
            /// エラー出力ボタン
            /// </summary>
            public const string OUT_ERR = "エラー出力";

            /// <summary>
            /// 削除ボタン
            /// </summary>
            public const string ERASURE = "削除";

            /// <summary>
            /// 改造登録ボタン
            /// </summary>
            public const string REVISE = "改造登録";

            /// <summary>
            /// 償却申請ボタン
            /// </summary>
            public const string SHOKYAKU_APPLY = "償却申請";

            /// <summary>
            /// 出力(連携)ボタン
            /// </summary>
            public const string OUT_FILE = "出力(連携)";

            /// <summary>
            /// クローズボタン
            /// </summary>
            public const string CLOSE = "クローズ";

            /// <summary>
            /// クリアボタン
            /// </summary>
            public const string CLEAR = "クリア";
        }

        /// <summary>
        /// ビューKey
        /// </summary>
        public static class VIEW_KEY
        {
            /// <summary>
            /// メッセージ
            /// </summary>
            public const string MESSAGE_ID = "MESSAGE";

            /// <summary>
            /// メッセージ区分
            /// </summary>
            public const string MESSAGE_TYPE = "MESSAGE_TYPE";
        }

        /// <summary>
        /// バッチ種別
        /// </summary>
        public static class BAT_TYPE
        {
            /// <summary>
            /// 実績集計
            /// </summary>
            public const string J = "J";

            /// <summary>
            /// 次期準備
            /// </summary>
            public const string N = "N";
        }

        /// <summary>
        /// 検索方法
        /// </summary>
        public static class SEARCH_METHOD
        {
            /// <summary>
            /// 先頭一致
            /// </summary>
            public const string FORWARD = "F";
            /// <summary>
            /// 部分一致
            /// </summary>
            public const string PARTIAL = "P";
        }

        /// <summary>
        /// クエリパラメータ
        /// 検索画面の検索結果を受け渡すクエリパラメータのキー
        /// </summary>
        public static class SEARCH_RESULT
        {
            /// <summary>
            /// 処理対象列
            /// </summary>
            public const string TARGET = "TARGET";
            /// <summary>
            /// 値
            /// </summary>
            public const string VALUE = "VALUE";
            /// <summary>
            /// 処理対象列
            /// </summary>
            public const string TARGET2 = "TARGET2";
            /// <summary>
            /// 値
            /// </summary>
            public const string VALUE2 = "VALUE2";
            /// <summary>
            /// 区分（汎用）
            /// </summary>
            public const string KBN = "KBN";
            /// <summary>
            /// 事業計画比較対象（年度）
            /// </summary>
            public const string COMP_YEAR = "COMP_YEAR";
            /// <summary>
            /// 事業計画比較対象（期間）
            /// </summary>
            public const string COMP_PERIOD = "COMP_PERIOD";
        }

        /// <summary>
        /// 事業計画周期
        /// </summary>
        public static class BP_CYCLE
        {
            /// <summary>
            /// 周期：月
            /// </summary>
            public const string MONTHLY = "M";
            /// <summary>
            /// 周期：四半期
            /// </summary>
            public const string QUARTER = "Q";
            /// <summary>
            /// 周期：半年
            /// </summary>
            public const string HALF = "H";
        }

        /// <summary>
        /// 予算単位検索　絞り込み区分
        /// </summary>
        public static class BUDGET_SELECT_KB
        {
            /// <summary>
            /// 制限なし（初期値）
            /// </summary>
            public const string NO_LIMIT = "1";
            /// <summary>
            /// 発注予算単位の検索
            /// </summary>
            public const string MAST_CONTRACT = "2";
            /// <summary>
            /// 事業計画ヘッダ情報の予算単位の検索
            /// </summary>
            public const string TRAN_BUSINESS = "3";
            /// <summary>
            /// 稟議決裁明細情報の発注予算単位の検索
            /// </summary>
            public const string TRAN_APPROVAL = "4";
        }

        /// <summary>
        /// 検査基準
        /// </summary>
        public static class VCH_BASIS_FLAG
        {
            /// <summary>
            /// 全て
            /// </summary>
            public const string ALL = null;
            /// <summary>
            /// 部門検収のみ
            /// </summary>
            public const string BUMON = "Y";

        }

        /// <summary>
        /// 事業計画ステータス
        /// </summary>
        public static class STATUS
        {
            /// <summary>
            /// 部門修正中
            /// </summary>
            public const string MODYFING = "01";
            /// <summary>
            /// 部門承認待（部門申請済）
            /// </summary>
            public const string REQUEST = "02";
            /// <summary>
            /// 経理承認待（部門承認済）
            /// </summary>
            public const string DEP_APPROVED = "03";
            /// <summary>
            /// 経理承認済
            /// </summary>
            public const string ACC_APPROVED = "04";

        }

        /// <summary>
        /// 固定資産ステータス
        /// </summary>
        public static class ASSETS_STATUS
        {
            /// <summary>
            /// 部門修正中
            /// </summary>
            public const string MODYFING = "01";
            /// <summary>
            /// 部門承認待（部門申請済）
            /// </summary>
            public const string REQUEST = "02";
            /// <summary>
            /// 経理承認待（部門承認済）
            /// </summary>
            public const string DEP_APPROVED = "03";
            /// <summary>
            /// 経理承認済
            /// </summary>
            public const string ACC_APPROVED = "04";
            /// <summary>
            /// 出力済
            /// </summary>
            public const string OUTPUT = "05";
            /// <summary>
            /// 会計連携済
            /// </summary>
            public const string COOPERATED = "06";
            /// <summary>
            /// 廃棄済
            /// </summary>
            public const string DISPOSAL = "07";
        }

        /// <summary>
        /// 固定資産番号
        /// </summary>
        public static class ASSETS_CODE
        {
            /// <summary>固定資産番号桁数</summary>
            public const int ASSETS_NO_SIZE = 6;
            /// <summary>版数桁数</summary>
            public const int REV_SIZE = 2;
            /// <summary>版数最大値</summary>
            public const string REV_MAX = "99";
        }

        /// <summary>
        /// 予算種別
        /// </summary>
        public static class BUDGET_TYPE
        {
            /// <summary>
            /// 予算内
            /// </summary>
            public const string WITHIN = "1";
            /// <summary>
            /// 予算外
            /// </summary>
            public const string OUTSIDE = "2";
        }

        /// <summary>
        /// 状態
        /// </summary>
        public static class STATUS_CODE
        {
            /// <summary>
            /// 未
            /// </summary>
            public const string NOT = "0";
            /// <summary>
            /// 済
            /// </summary>
            public const string COMP = "1";
            /// <summary>
            /// 一部済
            /// </summary>
            public const string SOME = "2";
            /// <summary>
            /// 不明
            /// </summary>
            public const string NONE = "9";
        }

        /// <summary>
        /// 経費フラグ
        /// </summary>
        public static class EXPENSES_FLAG
        {
            /// <summary>
            /// 経費でない
            /// </summary>
            public const string NO = " ";
            /// <summary>
            /// 経費
            /// </summary>
            public const string YES = "Y";

        }
    
        /// <summary>
        /// 実行中フラグ
        /// </summary>
        public static class RUNNING_FLAG
        {
            /// <summary>
            /// 対象外（実行中でない）
            /// </summary>
            public const string NOT = " ";
            /// <summary>
            /// 実行中
            /// </summary>
            public const string RUN = "Y";

        }

        /// <summary>
        /// 完了フラグ
        /// </summary>
        public static class COMP_FLG
        {
            /// <summary>完了済み</summary> 
            public const string C = "C";
            /// <summary>オープン中</summary> 
            public const string O = "O";
        }

        /// <summary>
        /// 事業計画表示金額
        /// </summary>
        public static class DISPLAY_AMT
        {
            /// <summary>
            /// 計画金額
            /// </summary>
            public const string PLAN_AMT = "1";
            /// <summary>
            /// 稟議決裁金額
            /// </summary>
            public const string APPROVED_AMT = "2";
            /// <summary>
            /// 発注済金額
            /// </summary>
            public const string ORDERED_AMT = "3";
            /// <summary>
            /// 検収済金額
            /// </summary>
            public const string CHECKED_AMT = "4";
        }

        /// <summary>
        /// 固定資産作成元
        /// </summary>
        public static class ASSETS_SRC
        {
            /// <summary>投資予算管理</summary> 
            public const string PEVEWAP = "1";
            /// <summary>会計</summary> 
            public const string ACCOUNT = "2";
            /// <summary>すべて</summary> 
            public const string ALL = "9";
        }

        /// <summary>
        /// 固定資産管理台帳のデータ登録元リソース
        /// </summary>
        public static class ASSETS_INSERT_ID
        {
            /// <summary>作成元が会計のデータ登録元リソース</summary> 
            public const string ACCOUNT = "BAT";
        }

        /// <summary>
        /// フラグ値
        /// </summary>
        public static class FLAG
        {
            /// <summary>
            /// フラグ(YES)
            /// </summary>
            public const string YES = "Y";
            /// <summary>
            /// フラグ(NO)
            /// </summary>
            public const string NO = "N";
        }
    
    }
}