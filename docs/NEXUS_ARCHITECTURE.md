# Nexus architecture

The Flutter core/design/features and FastAPI/Supabase architecture remains. No microservice or duplicated editor is introduced.

`core/project_library.dart` defines typed project kinds, collision-safe identity and deterministic query/filter ordering. `features/project_library.dart` projects existing controller data and scoped Magazine/Closet/Signature stores. It retains no project copy, signed URLs, photos or account-independent cache. Existing editors own mutations. The library rechecks initiating workspace and current ID before navigation, then reloads after editor return. The moodboard route has its own workspace guard.

This library is a continuation boundary suitable for later command navigation and a genuine 2D Sanctuary; it is not itself a spatial room. It indexes only loaded records and has no claim of remote completeness, cloud synchronization or timestamp sorting. Visible rows are batched by 20; filtering currently scans the loaded set. Corrupt modules are reported independently.

`core/project_backup.dart` retains typed three-module schema validation and the shared serialized local write queue. Archive version 2 adds a canonical per-module manifest: SHA-256 over UTF-8 canonical validated JSON, plus byte count. Object keys sort recursively; array order is meaningful. Metadata is outside the checksum scope. All imported files remain untrusted even when their checksums match.

The existing pinned `crypto` package supplies hashing; it is now a direct dependency. Version 1 decode remains supported and explicitly unverified. Export always emits version 2. Restore still writes one existing scoped preference document per confirmation with exact reviewed-snapshot checks; no multi-key transaction, new data category, encryption or cross-process coordination is implied.

Shared future boundaries: Cortex/AI/Intelligence/Muse → provider/task infrastructure; Camera/Lens/Vision → capture/computer vision; Persona/Identity/Signature → identity; Rewind/Archive/Magazine/Backup → archival services; Genesis/Atelier/Pro → design; Fabricverse/Fabric Lab → materials; Pulse/Social/Collective → authorization/moderation/collaboration; Spatial/World/Sanctuary → environments; Dreams/Gameverse/Play → games/narrative; Atmosphere/Aura/Experience Engine → personalization; OS/Portal → platform integrations; Cinema/Motion → media. Shared boundaries do not merge their distinct domain records or imply implemented subfeatures.

Live authorization remains on backend/RLS, never established by local UI guards. Credential/service/device/signing requirements remain in [the tracker](NEXUS_TRACKER.md) and existing [private-service guide](PRIVATE_SERVICE_VERIFICATION.md).
