using System.Collections.Generic;
using System.Data;
using System.Web.Mvc;
using System.Linq;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// コードマスタモデル
    /// </summary>
    public class CodeMasterModel
    {

        #region フィールド

        /// <summary>
        /// コードマスタ(DataTable)
        /// </summary>
        public readonly DataTable MasterData;

        #endregion

        #region プロパティ

        /// <summary>
        /// キー名
        /// </summary>
        public string KeyName { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="table"></param>
        public CodeMasterModel(DataTable table)
        {
            MasterData = table;
        }

        #endregion

        #region メソッド

        /// <summary>
        /// マスタデータをコード選択用リストに変換する
        /// </summary>
        /// <param name="brankText"></param>
        /// <returns></returns>
        public List<SelectListItem> ToKeyList(string brankText = null)
        {
            return this.CreateSelectList(MasterData, "VALUE", "VALUE", brankText);
        }

        /// <summary>
        /// マスタデータを名称変換テキストボックス用リストに変換する
        /// </summary>
        /// <param name="brankText"></param>
        /// <returns></returns>
        public List<SelectListItem> ToNameList(string brankText = null)
        {
            return this.CreateSelectList(MasterData, "VALUE", "NAME", brankText);
        }

        /// <summary>
        /// マスタデータを名称変換テキストボックス用リストに変換する
        /// </summary>
        /// <param name="brankText"></param>
        /// <returns></returns>
        public List<SelectListItem> ToNameBoxList(string brankText = null)
        {
            return this.CreateSelectList(MasterData, "VALUE", "VALUE : NAME", brankText);
        }

        /// <summary>
        /// マスタデータを名称変換用リストに変換する
        /// </summary>
        /// <param name="key"></param>
        /// <returns></returns>
        public string GetName(string key)
        {
            var items = this.CreateSelectList(MasterData, "VALUE", "NAME", null).Where(item => item.Value == key);
            return items.Any() ? items.First().Text : string.Empty;
        }

        private List<SelectListItem> CreateSelectList(DataTable table, string valuekey, string nameformat, string brankText = null)
        {
            var items = new List<SelectListItem>();
                
            //未選択項目を追加
            if ( brankText != null )
                items.Add(new SelectListItem(){ Value = string.Empty, Text = brankText });

            foreach (DataRow row in table.Rows)
            {
                var item = new SelectListItem() { Value = row[valuekey].ToString() };
                string text = nameformat;
                foreach (DataColumn column in table.Columns)
                    text = text.Replace(column.Caption, row[column.Caption].ToString());
                item.Text = text;
                items.Add(item);
            }
            return items;
        }

        #endregion

    }
}