using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// L0601Model
    /// </summary>
    public class L0601Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0601Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0601Result Result { get; set; }


        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0601Model()
        {
            this.Query = new L0601Query();
            this.Result = new L0601Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.Dialog;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件
        /// </summary>
        public class L0601Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 現状：年度
            /// </summary>
            public string C_LIST_YEAR { get; set; }

            /// <summary>
            /// 現状：今期
            /// </summary>
            public string C_LIST_P_TERM { get; set; }

            /// <summary>
            /// 現状：次期
            /// </summary>
            public string C_LIST_N_TERM { get; set; }

            /// <summary>
            /// 現状：周期
            /// </summary>
            public string C_LIST_CYCLE { get; set; }

            /// <summary>
            /// 現状：実行可否
            /// </summary>
            public string C_LIST_EXECTABLY { get; set; }

            /// <summary>
            /// 前回：処理内容
            /// </summary>
            public string L_LIST_PERIOD { get; set; }

            /// <summary>
            /// 前回：実施日時
            /// </summary>
            public string L_LIST_TIME { get; set; }

            /// <summary>
            /// 前回：ステータス
            /// </summary>
            public string L_LIST_STATUS { get; set; }

            /// <summary>
            /// 前回：メッセージ
            /// </summary>
            public string L_LIST_MESSAGE { get; set; }

            /// <summary>
            /// 実行ボタン無効フラグ
            /// </summary>
            public bool EXECUTE_INVALID { get; set; }

            /// <summary>
            /// 年度繰越 ( "0":繰越なし "1":繰越あり )
            /// </summary>
            public string YEAR_OVER { get; set; }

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

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0601Query()
            {
                //実行ボタン無効フラグ:無効
                EXECUTE_INVALID = true;
                //年度繰越:繰越なし
                YEAR_OVER = "0";
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0601Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// バッチ種別
            /// [BAT_TYPE]
            /// </summary>
            public ResultColumn BAT_TYPE { get; set; }

            /// <summary>
            /// 連携ファイル出力日時
            /// [CURRENT_VALUE]
            /// </summary>
            public ResultColumn CURRENT_VALUE { get; set; }

            /// <summary>
            /// バッチ終了日時
            /// [EFFEND_DATE]
            /// </summary>
            public ResultColumn EFFEND_DATE { get; set; }

            /// <summary>
            /// 最終処理結果
            /// [RESULT]
            /// </summary>
            public ResultColumn RESULT { get; set; }

            /// <summary>
            /// メッセージコード
            /// [MESSAGE_CD]
            /// </summary>
            public ResultColumn MESSAGE_CD { get; set; }

            /// <summary>
            /// メッセージ
            /// [MESSAGE]
            /// </summary>
            public ResultColumn MESSAGE { get; set; }

            /// <summary>
            /// 処理結果名称
            /// [RESULT_NAME]
            /// </summary>
            public ResultColumn RESULT_NAME { get; set; }

            /// <summary>
            /// 最終実行ユーザ
            /// [RUN_USER]
            /// </summary>
            public ResultColumn RUN_USER { get; set; }

            /// <summary>
            /// 実行中フラグ
            /// [RUNNING_FLAG]
            /// </summary>
            public ResultColumn RUNNING_FLAG { get; set; }

            /// <summary>
            /// 実行中ユーザ
            /// [RUNNING_USER]
            /// </summary>
            public ResultColumn RUNNING_USER { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0601Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.BAT_TYPE.Title = "バッチ種別";
                this.CURRENT_VALUE.Title = "連携ファイル出力日時";
                this.EFFEND_DATE.Title = "バッチ終了日時";
                this.RESULT.Title = "最終処理結果";
                this.RESULT_NAME.Title = "処理結果名称";
                this.RUN_USER.Title = "最終実行ユーザ";
                this.RUNNING_FLAG.Title = "実行中フラグ";
                this.RUNNING_USER.Title = "実行中ユーザ";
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
