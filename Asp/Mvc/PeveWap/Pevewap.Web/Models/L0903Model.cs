using System.Collections.Generic;
using Pevewap.Core.Models;
using System.Data;

namespace Pevewap.Web.Models
{
    /// <summary>
    /// プロジェクトコード検索画面モデル
    /// </summary>
    public class L0903Model : BaseModel
    {

        #region プロパティ

        /// <summary>
        /// 検索条件
        /// </summary>
        public L0903Query Query { get; set; }

        /// <summary>
        /// 検索結果
        /// </summary>
        public L0903Result Result { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public L0903Model()
        {
            this.Query = new L0903Query();
            this.Result = new L0903Result();
            base.HeaderType = Core.Models.BaseModel.HEADER_TYPE.DialogList;
        }

        #endregion

        #region クラス

        /// <summary>
        /// 検索条件・登録項目
        /// </summary>
        public class L0903Query : QueryModel
        {

            #region プロパティ

            /// <summary>
            /// 遷移先画面ID
            /// </summary>
            public string REDIRECT_SCREEN_ID { get; set; }

            /// <summary>
            /// 遷移元コントロール
            /// </summary>
            public string REDIRECT_SRC { get; set; }

            /// <summary>
            /// 選択値
            /// </summary>
            public string VALUE { get; set; }

            /// <summary>
            /// プロジェクトコード
            /// </summary>
            public string PROJECT_CODE { get; set; }

            /// <summary>
            /// プロジェクトコード検索方法
            /// </summary>
            public string PROJECT_CODE_SRCH_METHOD { get; set; }

            /// <summary>
            /// プロジェクト名称
            /// </summary>
            public string PROJECT_NAME { get; set; }

            /// <summary>
            /// プロジェクト名称検索方法
            /// </summary>
            public string PROJECT_NAME_SRCH_METHOD { get; set; }

            #endregion

        }

        /// <summary>
        /// 検索結果
        /// </summary>
        public class L0903Result : GridModel
        {

            #region プロパティ

            /// <summary>
            /// プロジェクトコード
            /// [C_X107D.CODE_KEY2]
            /// </summary>
            public ResultColumn X107_CODE_KEY2 { get; set; }

            /// <summary>
            /// ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ(PeveMaCS)
            /// [C_X107D.CHARACTERS_SHORT1]
            /// </summary>
            public ResultColumn X107_CHARACTERS_SHORT1 { get; set; }
            
            /// <summary>
            /// プロジェクト名称
            /// [C_X107D.CHARACTERS_LONG1]
            /// </summary>
            public ResultColumn X107_CHARACTERS_LONG1 { get; set; }

            #endregion

            #region コンストラクタ

            /// <summary>
            /// コンストラクタ
            /// </summary>
            public L0903Result()
            {
                //データテーブルを初期化
                Table = new DataTable();
                //カラムリストを初期化
                initResultColumns();
                this.X107_CODE_KEY2.Title = "プロジェクトコード";
                this.X107_CHARACTERS_SHORT1.Title = "ﾌﾟﾛｼﾞｪｸﾄｺｰﾄﾞ(PeveMaCS)";
                this.X107_CHARACTERS_LONG1.Title = "プロジェクト名称";
                //列の表示位置を設定
                this.X107_CODE_KEY2.Align = ResultColumn.ALIGN.CENTER;
                this.X107_CHARACTERS_SHORT1.Align = ResultColumn.ALIGN.CENTER;
                //列幅設定
                this.X107_CHARACTERS_LONG1.Width = 550;
                //ソートキーの設定
                this.X107_CODE_KEY2.SorkKey = "X107_CODE_KEY2";
                this.X107_CHARACTERS_SHORT1.SorkKey = "X107_CHARACTERS_SHORT1";
                this.X107_CHARACTERS_LONG1.SorkKey = "X107_CHARACTERS_LONG1";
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