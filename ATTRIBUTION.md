# Sources and attribution

The BNNS adapter is community work by the author of the original compatibility
patch. We did not write that C adapter. This repository adds a small local
preparation procedure and documents one successful launch test.

- [Original Reddit explanation and user reports](https://www.reddit.com/r/Logic_Studio/comments/1wi44jq/i_made_a_logic_pro_1122_compatibility_patch_for/)
- [Upstream adapter project](https://github.com/AlJazariEngineering/logic-pro-11-macos-27-bnns-fix)
- [Original release URL](https://github.com/NewtonPuff/logic-pro-11-macos-27-bnns-fix/releases/tag/logic-11.2.2-macos27)
- [starPaw installer and patch manifest](https://github.com/starPaw/logic-pro-11-macos27-launch-fix)

`manifest.json` is copied from starPaw's project; its MIT license is preserved
in [LICENSE.manifest](LICENSE.manifest). The manifest's upstream archive hash
is retained as originally published for provenance; `fetch_adapter.py` uses
the independently recorded hash of the archive actually reviewed.

The upstream C adapter is downloaded separately, not redistributed here. Its
licensing is separate from the manifest. Review the upstream terms before any
redistribution. Apple Logic Pro and its frameworks remain Apple's software;
you must supply your own installation and valid trial/license.

## Recorded hashes

| Item | SHA-256 |
|---|---|
| Original MAMachineLearning | `b7a4e954e202a605af48dc10f963de075def2ecdf4d1c239a7e5022eb3f125da` |
| Patched framework before signing | `646cd2dc6f1c14621333e35ca51074e8d5005cfe7144c9608ceffe4038d7376a` |
| Reviewed BNNSCompat.c | `6e7c972cf2be1149b09c3a30e11e922e83afbc3baf521cc3b1baad552f1d82e8` |
| Reviewed release archive | `7fb4e27890a659e3e4f2188b820180a4a7a8e121cb91419be5dbe62f93969a3a` |
| Different archive hash recorded by starPaw | `0a88f151b90b274c48e39f539316cd21665b0610a7de0f09bf3b1d1f15654161` |
