using System;
using System.Collections.Generic;

namespace EntityClassCodeGenerator
{
    /// <summary>
    /// データ型変換クラス
    /// </summary>
    public static class DataTypeConveter
    {
        /// <summary>
        /// 型名を別名（Int32 → int, String → string など）に変換する。
        /// </summary>
        /// <param name="dataTypeName">データ型の名前</param>
        /// <param name="allowDBNull">Null許容型を設定するかどうか</param>
        /// <param name="isAppendNull">Null許容型を設定するかどうか</param>
        /// <returns>変換後のデータ型の名前。</returns>
        public static string ConvertTypeNameForCSharp(string dataTypeName, bool allowDBNull, bool isAppendNull)
        {
            // 変換するデータ型のリスト
            Dictionary<string, string> types = new Dictionary<string, string>()
            {
                {"Int64", "long"},
                {"Byte", "byte"},
                {"Byte[]", "byte[]"},
                {"Boolean", "bool"},
                {"String", "string"},
                {"DateTime", "DateTime"},
                {"DateTimeOffset", "DateTimeOffset"},
                {"Decimal", "decimal"},
                {"Double", "double"},
                {"Int32", "int"},
                {"Int16", "short"},
                {"Single", "float"},
                {"Object", "object"},
                {"TimeSpan", "TimeSpan"},
                {"Guid", "Guid"},
                {"Microsoft.SqlServer.Types.SqlGeography", "Microsoft.SqlServer.Types.SqlGeography"},
                {"Microsoft.SqlServer.Types.SqlGeometry", "Microsoft.SqlServer.Types.SqlGeometry"},
                {"Microsoft.SqlServer.Types.SqlHierarchyId", "Microsoft.SqlServer.Types.SqlHierarchyId"}
            };

            // Null許容型のあるデータ型のリスト
            List<string> nullableTypes = new List<string>()
            {
                "long",
                "byte",
                "bool",
                "DateTime",
                "DateTimeOffset",
                "decimal",
                "int",
                "short",
                "TimeSpan",
                "Guid"
            };

            string typeName = types[dataTypeName];
            if (isAppendNull)
            {
                if (allowDBNull && nullableTypes.Contains(typeName))
                {
                    typeName += "?";
                }
            }

            return typeName;
        }

        /// <summary>
        /// 型名を別名（Int32 → int, String → string など）に変換する。
        /// </summary>
        /// <param name="dataTypeName">データ型の名前</param>
        /// <param name="allowDBNull">Null値を格納できるかどうか</param>
        /// <param name="isAppendNull">Null許容型を設定するかどうか</param>
        /// <returns>変換後のデータ型の名前。</returns>
        public static string ConvertTypeNameForVB(string dataTypeName, bool allowDBNull, bool isAppendNull)
        {
            // 変換するデータ型のリスト
            Dictionary<string, string> types = new Dictionary<string, string>()
            {
                {"Int64", "Long"},
                {"Byte", "Byte"},
                {"Byte[]", "Byte"},
                {"Boolean", "Boolean"},
                {"String", "String"},
                {"DateTime", "DateTime"},
                {"DateTimeOffset", "DateTimeOffset"},
                {"Decimal", "Decimal"},
                {"Double", "Double"},
                {"Int32", "Integer"},
                {"Int16", "Short"},
                {"Single", "Single"},
                {"Object", "Object"},
                {"TimeSpan", "TimeSpan"},
                {"Guid", "Guid"},
                {"Microsoft.SqlServer.Types.SqlGeography", "Microsoft.SqlServer.Types.SqlGeography"},
                {"Microsoft.SqlServer.Types.SqlGeometry", "Microsoft.SqlServer.Types.SqlGeometry"},
                {"Microsoft.SqlServer.Types.SqlHierarchyId", "Microsoft.SqlServer.Types.SqlHierarchyId"}
            };

            // Null許容型のあるデータ型のリスト
            List<string> nullableTypes = new List<string>()
            {
                "Long",
                "Byte",
                "Boolean",
                "DateTime",
                "DateTimeOffset",
                "Decimal",
                "Integer",
                "Short",
                "TimeSpan",
                "Guid"
            };

            string typeName = types[dataTypeName];
            if (isAppendNull)
            {
                if (allowDBNull && nullableTypes.Contains(typeName))
                {
                    typeName += "?";
                }
            }

            return typeName;
        }

    }
}
