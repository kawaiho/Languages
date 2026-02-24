using Pevewap.Core.Models;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// 部門検索画面モデル
    /// </summary>
    public class L0907Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0907Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0907Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0907Model()
        {
            this.Query = new L0907Query();
            this.Result = new L0907Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0907Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 選択値
            /// </summary>
            public string VALUE { get; set; }

            /// <summary>
            /// 部門コード
            /// </summary>
            public string DEP_CODE { get; set; }

            /// <summary>
            /// 部門名称
            /// </summary>
            public string DEP_NAME { get; set; }

            /// <summary>
            /// 部門コード検索方法
            /// </summary>
            public string DEP_CODE_SRCH_METHOD { get; set; }

            /// <summary>
            /// 部門名称検索方法
            /// </summary>
            public string DEP_NAME_SRCH_METHOD { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0907Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// 部門コード
            /// </summary>
            public ResultColumn ROWKEY { get; set; }

            /// <summary>
            /// 部門名称
            /// </summary>
            public ResultColumn DEP_NAME { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0907Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                this.ROWKEY.Title = "部門コード";
                this.DEP_NAME.Title = "部門名称";
                this.ROWKEY.Align = ResultColumn.ALIGN.CENTER;
                this.DEP_NAME.Align = ResultColumn.ALIGN.LEFT;
                this.ROWKEY.Width = 100;
                this.DEP_NAME.Width = 750;
                this.ROWKEY.SorkKey = "DEP_CODE";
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