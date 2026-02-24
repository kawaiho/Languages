using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Reflection;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// グリッドモデル
    /// </summary>
    public class GridModel
    {

        #region フィールド

        /// <summary>
        /// データテーブル
        /// </summary>
        public DataTable Table;
        
        /// <summary>
        /// 列リスト
        /// </summary>
        protected List<ResultColumn> columnList = new List<ResultColumn>();

        #endregion

        #region メソッド

        /// <summary>
        /// カラムモデルを初期化する
        /// カラムリストを自動作成する
        /// </summary>
        protected void initResultColumns()
        {
            columnList.Clear();
            foreach (PropertyInfo property in this.GetType().GetProperties())
                if (property.PropertyType == typeof(ResultColumn))
                {
                    string name = property.Name;
                    ResultColumn column = (ResultColumn)property.GetValue(this, null);
                    if (column == null)
                    {
                        column = new ResultColumn() { Visible = true, Name = name };
                        var method = property.GetSetMethod();
                        method.Invoke(this, new Object[1] { column });
                    }
                    columnList.Add((ResultColumn)property.GetValue(this, null));
                }
        }


        /// <summary>
        /// カラムモデルをリスト形式で取得する
        /// </summary>
        /// <returns></returns>
        public virtual List<ResultColumn> GetColumnList()
        {
            return GetColumnList(false);
        }

        /// <summary>
        /// カラムモデルをリスト形式で取得する
        /// </summary>
        /// <param name="isExcel">trueの場合ボタンタイプのセルを出力しない。</param>
        /// <returns></returns>
        public virtual List<ResultColumn> GetColumnList(bool isExcel)
        {
            return isExcel ? this.columnList.Where<ResultColumn>(x => x.Type != ResultColumn.TYPE.BUTTON).ToList() : this.columnList;
        }

        #endregion

    }
}