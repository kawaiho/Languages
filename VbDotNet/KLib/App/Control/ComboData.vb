Namespace App.Control

    Public Enum ComboKeyOption
        index
        value
        display
    End Enum

    Public Class ComboData

        Public Sub New(ByVal opt As ComboKeyOption, ByVal obj As Object)
            Select Case opt
                Case comboKeyOption.index
                    _comboKeyOption = comboKeyOption.index
                    _index = CInt(obj)
                    _value = ""
                    _display = ""
                Case comboKeyOption.value
                    _comboKeyOption = comboKeyOption.value
                    _index = -1
                    _value = CStr(obj)
                    _display = ""
                Case comboKeyOption.display
                    _comboKeyOption = comboKeyOption.display
                    _index = -1
                    _value = ""
                    _display = CStr(obj)
            End Select
        End Sub

        Private _comboKeyOption As ComboKeyOption
        Public ReadOnly Property comboKeyOption() As ComboKeyOption
            Get
                Return _comboKeyOption
            End Get
        End Property

        'インデックス（0からの連番）
        Private _index As Integer
        Public Property index() As Integer
            Get
                Return _index
            End Get
            Set(ByVal value As Integer)
                _index = value
            End Set
        End Property

        'コード
        Private _value As String
        Public Property value() As String
            Get
                Return _value
            End Get
            Set(ByVal value As String)
                _value = value
            End Set
        End Property


        '表示する値
        Private _display As String
        Public Property display() As String
            Get
                Return _display
            End Get
            Set(ByVal value As String)
                _display = value
            End Set
        End Property

    End Class

End Namespace
