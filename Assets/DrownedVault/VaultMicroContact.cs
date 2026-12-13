using UnityEngine;

namespace Blob.DrownedVault
{
    [DisallowMultipleComponent]
    public sealed class VaultMicroContact : MonoBehaviour
    {
        private void Awake()
        {
            // The usual centimetre-scale skin can fill the entire starter passage.
            foreach (var shape in GetComponents<Collider>())
                shape.contactOffset = 0.00005f;
        }
    }
}
