Public Class ControlUtilTest

    Private Sub frmControl_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Try
            KLib.App.Control.ComboClass.SetComboBox(Me.ComboBox1, KLib.DebugUtil.MakeData.DataTableForComboBox)
            KLib.App.Control.ComboClass.SetComboBox(Me.ComboBox2, KLib.DebugUtil.MakeData.DataTableForComboBox)


        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    'BackColor
    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        KLib.Util.ControlUtil.ChangeBackColorForTextBox(Me.Panel1, Color.Red)

    End Sub

    'Enable
    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        KLib.Util.ControlUtil.SetEnable(Me.Panel1, False)

    End Sub

    'Clear
    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        'MyLib.MyControl.ClearForAllControls(Me.Panel1, True)

        'MyLib.MyControl.ClearForCheckBox(Me.Panel1)
        'MyLib.MyControl.ClearForCheckBox(Me.Panel1, "CheckBox", True)
        'MyLib.MyControl.ClearForComboBox(Me.Panel1, "Box", 1)
        'MyLib.MyControl.ClearForTextBox(Me.GroupBox1, "Text", False)
        KLib.Util.ControlUtil.ClearForLabel(Me.Panel1, "Label")

    End Sub

    '調べる
    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        'コンテナかどうか
        Console.WriteLine(KLib.Util.ControlUtil.IsContainer(Me.GroupBox1))
        Console.WriteLine(KLib.Util.ControlUtil.IsContainer(Me))
        Console.WriteLine(KLib.Util.ControlUtil.IsContainer(Me.TextBox1))

        'タイプが同じかどうか
        Console.WriteLine(KLib.Util.ControlUtil.IsSameType(Me.GroupBox1.GetType, GetType(GroupBox)))
        Console.WriteLine(KLib.Util.ControlUtil.IsSameType(Me.DateTextBox1.GetType, GetType(GroupBox)))
        Console.WriteLine(KLib.Util.ControlUtil.IsSameType(Me.DateTextBox1.GetType, GetType(TextBox)))

    End Sub

    Private Sub TestButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles TestButton.Click

    End Sub
End Class