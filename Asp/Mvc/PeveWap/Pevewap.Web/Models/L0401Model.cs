using Pevewap.Core.Const;
using Pevewap.Core.Models;
using System;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 稟議決裁固定資産設定モデル
    /// </summary>
    public class L0401Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0401Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0401Result Result { get; set; }

        /// <summary>
        /// グリッド編集
        /// </summary>
        public List<L0401GridEdit> GridEdit { get; set; }

        /// <summary>
        /// 選択（チェックボックス）
        /// </summary>
        public List<string> SelectedKeys { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0401Model()
        {
            this.Query = new L0401Query();
            this.Result = new L0401Result();
            this.SelectedKeys = new List<string>();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 画面遷移受け渡しパラメータ
        /// </summary>
        public class L0401Param
        {

            #region プロパティ

            /// <summary>
            /// 伝票番号
            /// </summary>
            public string ORDER_NUM { get; set; }

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public string MODEL_NUMBER { get; set; }

            /// <summary>
            /// 固定資産金額
            /// </summary>
            public string AMOUNT { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0401Query : QueryModel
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
            /// 処理対象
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
            /// 会社コード
            /// </summary>
            public string CCN { get; set; }

            /// <summary>
            /// 起案予算単位
            /// </summary>
            public string DRAFT_BUDGET { get; set; }

            /// <summary>
            /// 起算予算単位名称
            /// </summary>
            public string DRAFT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 発注予算単位
            /// </summary>
            public string CONTRACT_BUDGET { get; set; }

            /// <summary>
            /// 発注予算単位名称
            /// </summary>
            public string CONTRACT_BUDGET_NAME { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public string APPROVAL_NO { get; set; }

            /// <summary>
            /// 稟議枝番
            /// </summary>
            public string APPROVAL_BNO { get; set; }

            /// <summary>
            /// 案件名称
            /// </summary>
            public string SUBJECT_NAME { get; set; }

            /// <summary>
            /// 伝票番号
            /// </summary>
            public string ORDER_NUM { get; set; }

            /// <summary>
            /// 品名
            /// </summary>
            public string ITEM_DESCRIPTION { get; set; }

            /// <summary>
            /// 数量
            /// </summary>
            public string QTY_ORD { get; set; }

            /// <summary>
            /// 伝票金額
            /// </summary>
            public string ORD_AMT { get; set; }

            /// <summary>
            /// 検収済金額
            /// </summary>
            public string CHECKED_AMT { get; set; }

            /// <summary>
            /// 振分済金額
            /// </summary>
            public string DIVIDED_AMT { get; set; }

            /// <summary>
            /// 振分金額計
            /// </summary>
            public string DIVIDED_AMT_SUM { get; set; }

            /// <summary>
            /// 残金額
            /// </summary>
            public string LEFT_AMT { get; set; }

            /// <summary>
            /// WF連携固定資産番号リスト
            /// </summary>
            public string ASSETS_NO_LIST { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0401Query()
            {
                CCN = SystemConst.CCN_DEFAULT;
            }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0401Result : GridModel, IDisposable
        {

            #region プロパティ

            /// <summary>
            /// 破棄済み
            /// </summary>
            public bool IsDisposed { get; private set; }

            /// <summary>
            /// 初期表示時のデータテーブル(登録時の変更チェック用)
            /// </summary>
            public DataTable InitialTable;

            /// <summary>
            /// 固定資産番号
            /// </summary>
            public ResultColumn ASSETS_NO { get; set; }

            /// <summary>
            /// 版数
            /// </summary>
            public ResultColumn REVISION { get; set; }

            /// <summary>
            /// 固定資産検索ボタンの値
            /// </summary>
            public ResultColumn ASSETS_NO_SRC { get; set; }

            /// <summary>
            /// 固定資産検索ボタン
            /// </summary>
            public ResultColumn ASSETS_NO_SRC_BUTTON { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public ResultColumn ASSETS_NAME { get; set; }

            /// <summary>
            /// 機番
            /// </summary>
            public ResultColumn MODEL_NUMBER { get; set; }

            /// <summary>
            /// 固定資産金額
            /// </summary>
            public ResultColumn AMOUNT { get; set; }

            /// <summary>
            /// 固定資産金額リンク
            /// </summary>
            public ResultColumn AMOUNT_LINK { get; set; }

            /// <summary>
            /// 稟議決裁番号
            /// </summary>
            public ResultColumn APPROVAL_NO { get; set; }

            /// <summary>
            /// 枝番
            /// </summary>
            public ResultColumn APPROVAL_BNO { get; set; }

            /// <summary>
            /// 振分金額
            /// </summary>
            public ResultColumn DIVIDED_AMT { get; set; }

            /// <summary>
            /// 振分備考
            /// </summary>
            public ResultColumn REMARKS { get; set; }

            /// <summary>
            /// 振分日
            /// </summary>
            public ResultColumn DIVIDED_DATE { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0401Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                InitialTable = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.ASSETS_NO.Title = "固定資産番号";
                this.REVISION.Title = "版数";
                this.ASSETS_NAME.Title = "固定資産名";
                this.MODEL_NUMBER.Title = "機番";
                this.AMOUNT.Title = "固定資産金額";
                this.APPROVAL_NO.Title = "稟議決裁番号";
                this.APPROVAL_BNO.Title = "枝番";
                this.DIVIDED_AMT.Title = "振分金額";
                this.REMARKS.Title = "振分備考";
                this.DIVIDED_DATE.Title = "振分日";
                //非表示列の設定
                this.ASSETS_NO_SRC.Visible = false;
                this.AMOUNT_LINK.Visible = false;
                //列の位置
                this.ASSETS_NO.Align = ResultColumn.ALIGN.CENTER;
                this.REVISION.Align = ResultColumn.ALIGN.CENTER;
                this.ASSETS_NO_SRC_BUTTON.Align = ResultColumn.ALIGN.CENTER;
                this.APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.DIVIDED_DATE.Align = ResultColumn.ALIGN.CENTER;
                //列の幅を設定
                this.ASSETS_NO.Width = 80;
                this.REVISION.Width = 30;
                this.ASSETS_NO_SRC_BUTTON.Width = 40;
                this.ASSETS_NAME.Width = 300;
                this.MODEL_NUMBER.Width = 150;
                this.REMARKS.Width = 318;
                this.APPROVAL_NO.Width = 80;
                this.APPROVAL_BNO.Width = 30;
                // 列のタイプを設定
                this.AMOUNT.Type = ResultColumn.TYPE.CURRENCY;
                this.DIVIDED_AMT.Type = ResultColumn.TYPE.CURRENCY;
                this.ASSETS_NO_SRC_BUTTON.Type = ResultColumn.TYPE.BUTTON;
                this.DIVIDED_DATE.Type = ResultColumn.TYPE.YEAR_MONTH_DAY;
                //編集列を設定
                this.DIVIDED_AMT.CanEdit = true;
                this.REMARKS.CanEdit = true;
                //参照列を設定
                this.ASSETS_NO.ReadOnly = true;
                this.REVISION.ReadOnly = true;
                this.ASSETS_NAME.ReadOnly = true;
                this.MODEL_NUMBER.ReadOnly = true;
                this.AMOUNT.ReadOnly = true;
                this.APPROVAL_NO.ReadOnly = true;
                this.APPROVAL_BNO.ReadOnly = true;
                //リンクキーの設定
                this.AMOUNT.LinkKey = this.AMOUNT_LINK.Name;
                this.ASSETS_NO_SRC_BUTTON.VisibleForSetUp = false;
            }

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

            #endregion

            #region デストラクタ

            /// <summary>
            /// デストラクタ
            /// </summary>
            ~L0401Result()
            {
                Dispose(false);
            }

            /// <summary>
            /// 破棄します
            /// </summary>
            public void Dispose()
            {
                Dispose(true);
                GC.SuppressFinalize(this);
            }

            /// <summary>
            /// 破棄します
            /// </summary>
            /// <param name="disposing">管理リソースを破棄します</param>
            protected virtual void Dispose(bool disposing)
            {
                if (!IsDisposed)
                {
                    if (disposing && InitialTable != null)
                    {
                        InitialTable.Dispose();
                        InitialTable = null;
                    }
                    IsDisposed = true;
                }
            }

            #endregion

        }

        /// <summary>
        /// グリッド編集モデル
        /// </summary>
        public class L0401GridEdit : GridEditModel
        {

            #region プロパティ

            /// <summary>
            /// 振分金額
            /// </summary>
            public string DIVIDED_AMT { get; set; }

            /// <summary>
            /// 振分備考
            /// </summary>
            public string REMARKS { get; set; }

            #endregion

        }

        #endregion

    }
}