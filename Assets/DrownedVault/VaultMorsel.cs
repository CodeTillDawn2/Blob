using UnityEngine;

namespace Blob.DrownedVault
{
    [DisallowMultipleComponent]
    [RequireComponent(typeof(Rigidbody), typeof(BoxCollider))]
    public sealed class VaultMorsel : MonoBehaviour, ICanBeDigested
    {
        [SerializeField, Min(0f)] private float nutrition = 0.1f;
        [SerializeField, Min(0.001f)] private float durability = 12f;
        private float remaining;

        private void Awake()
        {
            remaining = durability;
        }

        public float BeDigested(float digestDamage)
        {
            if (remaining <= 0 || digestDamage <= 0) return 0;
            float consumed = Mathf.Min(remaining, digestDamage);
            remaining -= consumed;
            if (remaining <= 0) Destroy(gameObject);
            return nutrition * (consumed / durability);
        }
    }
}
