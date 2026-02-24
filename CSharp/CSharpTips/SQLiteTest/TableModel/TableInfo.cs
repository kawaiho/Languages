using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace SQLiteTest.TableModel
{
    public class TableInfo
    {
        public string TableName { get; set; }
        public Int64 Cid { get; set; }
        public string ColumnName { get; set; }
        public string Type { get; set; }
        public Int64 NotNull { get; set; }
        public string Dflt_value { get; set; }
        public Int64 Pk { get; set; }
    }
}
