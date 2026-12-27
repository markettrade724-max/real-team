using Godot;
using System.Collections.Generic;

public partial class MnemonicTerminalSacrificeBlade : Node3D
{
	[Export] public float BaseDamage { get; set; } = 25.0f;
	[Export] public float IdentityCostPerSwing { get; set; } = 10.0f;
	[Export] public float MaxIdentity { get; set; } = 100.0f;

	private float _currentIdentity;
	private MeshInstance3D _bladeMeshInstance;
	private ShaderMaterial _bladeMaterial;
	private List<Vector3> _shardVertices = new List<Vector3>();

	public override void _Ready()
{
		_currentIdentity = MaxIdentity;
		_bladeMeshInstance = new MeshInstance3D();
		AddChild(_bladeMeshInstance);

		_bladeMaterial = new ShaderMaterial();
		_bladeMaterial.Shader = GD.Load<Shader>("res://shaders/memory_blade.gdshader");
		_bladeMeshInstance.MaterialOverride = _bladeMaterial;

		GenerateShardBladeGeometry();
	}

	public void PerformHeavyAttack(Node3D target)
{
		if (_currentIdentity <= IdentityCostPerSwing)
		{
			GD.Print("Identity depleted. Cannot sacrifice further memories.");
			return;
		}

		_currentIdentity -= IdentityCostPerSwing;
		float identityRatio = _currentIdentity / MaxIdentity;

		_bladeMaterial.SetShaderParameter("identity_health_ratio", identityRatio);
		_bladeMaterial.SetShaderParameter("pulse_trigger", 1.0f);

		float finalDamage = BaseDamage + (IdentityCostPerSwing * 2.5f);
		ApplyDamageToSilenceHunter(target, finalDamage);

		ShrinkBladeGeometry();
	}

	private void GenerateShardBladeGeometry()
{
		var st = new SurfaceTool();
		st.Begin(Mesh.PrimitiveType.Triangles);

		_shardVertices.Clear();
		_shardVertices.Add(new Vector3(0.0f, 1.5f, 0.0f));
		_shardVertices.Add(new Vector3(-0.2f, -1.0f, 0.1f));
		_shardVertices.Add(new Vector3(0.2f, -1.0f, -0.1f));
		_shardVertices.Add(new Vector3(0.0f, -1.2f, 0.2f));

		for (int i = 0; i < _shardVertices.Count;
			i++)
		{
			st.SetNormal(Vector3.Up);
			st.AddVertex(_shardVertices[i]);
		}

		st.AddIndex(0);
		st.AddIndex(1);
		st.AddIndex(2);

		st.AddIndex(0);
		st.AddIndex(2);
		st.AddIndex(3);

		_bladeMeshInstance.Mesh = st.Commit();
	}

	private void ShrinkBladeGeometry()
{
		var scale = Scale;
		scale *= 0.9f;
		Scale = scale;
	}

	private void ApplyDamageToSilenceHunter(Node3D target, float damage)
{
		if (target != null && target.HasMethod("TakeMemoryDamage"))
		{
			target.Call("TakeMemoryDamage", damage);
		}
	}
}