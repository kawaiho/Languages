Imports KLib.App.Control

Public Class frmEvent

    Private Sub frmEvent_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load
        SetEventHandler()
        SetComboBox()
    End Sub

    Private Sub SetEventHandler()

        Dim c As New KLib.App.EventClass(Me)
        AddHandler Me.TextBox1.Enter, AddressOf c.金額TextBox_Enter
        AddHandler Me.TextBox1.Validating, AddressOf c.金額TextBox_Validating
        AddHandler Me.TextBox2.Validating, AddressOf c.ゼロTextBox_Validating

        c.SetPairControl(Me.会社TextBox, Me.会社ComboBox)
        AddHandler Me.会社TextBox.Validating, AddressOf c.PairTextBox_Validating
        AddHandler Me.会社ComboBox.SelectedIndexChanged, AddressOf c.PairComboBox_SelectedIndexChanged

        c.SetPairControl(Me.会社TextBox2, Me.会社ComboBox2)
        AddHandler Me.会社TextBox2.Validating, AddressOf c.PairTextBox_Validating
        AddHandler Me.会社ComboBox2.SelectedIndexChanged, AddressOf c.PairComboBox_SelectedIndexChanged

        c.SetPairControl(Me.会社TextBox3, Me.会社ComboBox3)
        AddHandler Me.会社TextBox3.Validating, AddressOf c.PairTextBox_Validating
        AddHandler Me.会社ComboBox3.SelectedIndexChanged, AddressOf c.PairComboBox_SelectedIndexChanged

    End Sub

    Private Sub SetComboBox()

        Dim comboBox As ComboBox = Nothing
        Dim dt As DataTable = Nothing

        Try
            'コンボボックス１
            comboBox = Me.会社ComboBox

            'データベースから取得するなら以下のようなSQL文にする
            'dt = GetDataTable("SELECT 統合コード AS ValueMember,会社名 AS DisplayMember FROM 会社マスタ")
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            ComboClass.AddComboOption(ComboClass.コンボ追加オプション.未選択を追加, dt)

            If dt IsNot Nothing Then
                ComboClass.SetComboBox(comboBox, dt)
            End If


            'コンボボックス２
            comboBox = Me.会社ComboBox2
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            ComboClass.AddComboOption(ComboClass.コンボ追加オプション.追加しない, dt)

            If dt IsNot Nothing Then
                ComboClass.SetComboBox(comboBox, dt)
            End If


            'コンボボックス３
            comboBox = Me.会社ComboBox3
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            ComboClass.AddComboOption(ComboClass.コンボ追加オプション.全てを追加, dt)

            If dt IsNot Nothing Then
                ComboClass.SetComboBox(comboBox, dt)
            End If


        Catch ex As Exception
            Throw New Exception(comboBox.Name & " コンボボックスのセットでエラーが発生しました。", ex)
        End Try

    End Sub

End Class