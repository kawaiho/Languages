Namespace Meta

    Public Structure DefMethod
        Public ObjectName As String     'オブジェクト名
        Public Accessibility As String  'アクセシビリティ
        Public Accessibility2 As String 'その他のアクセシビリティ
        Public ReturnValue As String    '戻り値
        Public Name As String           'メソッド名
        Public ParameterName() As String     '引数
        Public ParameterType() As String     '引数
    End Structure

End Namespace
