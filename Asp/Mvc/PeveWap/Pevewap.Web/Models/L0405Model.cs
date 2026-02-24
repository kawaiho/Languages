using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 固定資産登録準備モデル
    /// </summary>
    public class L0405Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public L0405Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0405Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0405Model()
        {
            this.Query = new L0405Query();
            this.Result = new L0405Result();
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0405Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 固定資産番号（引数）
            /// </summary>
            public string ASSETS_NO { get; set; }

            /// <summary>
            /// 版数（引数）
            /// </summary>
            public string REVISION { get; set; }

            /// <summary>
            /// 会社コード
            /// </summary>
            public string CCN { get; set; }

            /// <summary>
            /// データ登録日時
            /// </summary>
            public string INSERT_DTM { get; set; }

            /// <summary>
            /// データ登録元リソース
            /// </summary>
            public string INSERT_ID { get; set; }

            /// <summary>
            /// 固定資産追加件数
            /// </summary>
            public string ADD_COUNT { get; set; }

            /// <summary>
            /// 固定資産名
            /// </summary>
            public string ASSETS_NAME { get; set; }

            /// <summary>
            /// 備考
            /// </summary>
            public string REMARKS { get; set; }

            /// <summary>
            /// ステータス
            /// </summary>
            public string STATUS { get; set; }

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
            /// 経費
            /// </summary>
            public bool EXPENSES_FLAG { get; set; }

            /// <summary>
            /// 計画部門コード
            /// </summary>
            public string PLAN_BUMON_CODE { get; set; }

            /// <summary>
            /// 計画部門名称
            /// </summary>
            public string PLAN_BUMON_NAME { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0405Result : GridModel
        {

            #region プロパティ

            public ResultColumn C_L210D_ASSETS_NO { get; set; }

            public ResultColumn C_L210D_REVISION { get; set; }

            public ResultColumn C_L210D_ASSETS_NAME { get; set; }

            public ResultColumn C_L210D_REMARKS { get; set; }

            public ResultColumn C_L210D_APPROVAL_NO { get; set; }

            public ResultColumn C_L210D_APPROVAL_BNO { get; set; }

            public ResultColumn C_L210D_EXPENSES_FLAG { get; set; }


            public ResultColumn C_L210D_PLAN_BUMON_CODE { get; set; }

            public ResultColumn C_L210D_PLAN_BUMON_NAME { get; set; }

            public ResultColumn ASSETS_NO_LINK { get; set; }

            public int UpdateCount { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0405Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                initResultColumns();
                //リストの列ヘッダータイトルを設定する。
                this.C_L210D_ASSETS_NO.Title = "固定資産番号";
                this.C_L210D_REVISION.Title = "版数";
                this.C_L210D_ASSETS_NAME.Title = "固定資産名";
                this.C_L210D_REMARKS.Title = "固定資産備考";
                this.C_L210D_APPROVAL_NO.Title = "稟議決裁番号";
                this.C_L210D_APPROVAL_BNO.Title = "枝番";
                this.C_L210D_EXPENSES_FLAG.Title = "経費";
                this.C_L210D_PLAN_BUMON_CODE.Title = "計画部門";
                this.C_L210D_PLAN_BUMON_NAME.Title = "計画部門名";
                //列の位置
                this.C_L210D_ASSETS_NO.Align = ResultColumn.ALIGN.CENTER;
                this.C_L210D_REVISION.Align = ResultColumn.ALIGN.CENTER;
                this.C_L210D_APPROVAL_NO.Align = ResultColumn.ALIGN.CENTER;
                this.C_L210D_APPROVAL_BNO.Align = ResultColumn.ALIGN.CENTER;
                this.C_L210D_EXPENSES_FLAG.Align = ResultColumn.ALIGN.CENTER;
                this.C_L210D_PLAN_BUMON_CODE.Align = ResultColumn.ALIGN.CENTER;
                // 列の非表示
                this.ASSETS_NO_LINK.Visible = false;
                //ソートキーの設定
                this.C_L210D_ASSETS_NO.SorkKey = "C_L210D_ASSETS_NO";
                //リンクキーの設定
                this.C_L210D_ASSETS_NO.LinkKey = this.ASSETS_NO_LINK.Name;
                this.ASSETS_NO_LINK.VisibleForSetUp = false;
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