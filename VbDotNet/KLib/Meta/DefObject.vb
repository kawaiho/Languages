Namespace Meta

    Public Structure DefObject
        Public Name As String                   'オブジェクト名
        Public sNamespace As String             '名前空間
        Public FullName As String               '完全限定名
        Public DeclaringType As System.Type     'このメンバを宣言するクラス
        Public BaseType As System.Type          '直接の継承元
        Public Attributes As System.Reflection.TypeAttributes '属性
    End Structure

End Namespace
