using System.Collections.Generic;
using System.Data;

namespace EntityClassCodeGenerator
{
    interface IDataAccessor
    {
        DataTable GetTableSchema(string sql);
        DataTable GetTableSchema(string schema, string tableName);
        DataTable GetTableData(string sql);
        List<string> GetSchemas();
        List<string> GetTables(string schema);
        List<string> GetViews(string schema);
        DataTable GetComments(string schema, string tableName);
    }
}