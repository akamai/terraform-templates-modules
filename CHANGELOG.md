# [2.2.0](https://github.com/akamai/terraform-templates-modules/compare/v2.1.0...v2.2.0) (2026-12-28)


### Features

* **aap-asm:** upgrade client lists (DOHRMY-164) ([30e9d9c](https://github.com/akamai/terraform-templates-modules/commit/30e9d9cb19eec2011b2105a088586c65696d198a)), closes [#71](https://github.com/akamai/terraform-templates-modules/issues/71) [#75](https://github.com/akamai/terraform-templates-modules/issues/75)
* **pm:** upgrade PM rule format to 2026-09-30 (DOHRMY-167) ([902600c](https://github.com/akamai/terraform-templates-modules/commit/902600c3e630f245fae8e0d59bead7343d9acf81)), closes [#73](https://github.com/akamai/terraform-templates-modules/issues/73) [#75](https://github.com/akamai/terraform-templates-modules/issues/75)



# [2.1.0](https://github.com/akamai/terraform-templates-modules/compare/v2.0.4...v2.1.0) (2026-11-11)


### Bug Fixes

* **delivery-media:** address PR review suggestions ([4461be3](https://github.com/akamai/terraform-templates-modules/commit/4461be3fbab42b0be2de674c9f5b28987aaa01d1))


### Features

* add AMD delivery media module ([6126237](https://github.com/akamai/terraform-templates-modules/commit/6126237df94408d0472c581d4ccaeb8c1cdfa5de))
* **amd:** add adaptive media delivery module ([d89efd6](https://github.com/akamai/terraform-templates-modules/commit/d89efd614b41a70bba5be8ab0bcad4eb13506397))
* **delivery-media:** add AMD delivery module ([ce61541](https://github.com/akamai/terraform-templates-modules/commit/ce6154197c9f4dd8c79bbb34e6ac4fa272fec577))
* **delivery-media:** default enable_debug=false, drop prod-activation validations ([7a62082](https://github.com/akamai/terraform-templates-modules/commit/7a6208203f07d8408a7f8d79bcbf6b81e56e8a28))



## [2.0.4](https://github.com/akamai/terraform-templates-modules/compare/v2.0.3...v2.0.4) (2026-09-07)


### Bug Fixes

* changes to dom modules so that edgerc imput is optional ([7244e64](https://github.com/akamai/terraform-templates-modules/commit/7244e64229396c3eb50b2c34f5613c774633ad96))



## [2.0.3](https://github.com/akamai/terraform-templates-modules/compare/v2.0.2...v2.0.3) (2026-09-07)


### Bug Fixes

* **ds2:** add app_sec_configs to prevent provider 10.3 drift ([c4a87ef](https://github.com/akamai/terraform-templates-modules/commit/c4a87ef186c1aa8cbc7ad582bddff560aa215b94))



## [2.0.2](https://github.com/akamai/terraform-templates-modules/compare/v2.0.1...v2.0.2) (2026-09-07)


### Bug Fixes

* adding wildcard support for dom in main.tf ([684e7bc](https://github.com/akamai/terraform-templates-modules/commit/684e7bcb2c9999243b363e91d6853f844fc62425))



## [2.0.1](https://github.com/akamai/terraform-templates-modules/compare/v2.0.0...v2.0.1) (2026-07-17)


### Bug Fixes

* Include DOM and DS2 to GH validations and docs workflows ([d351d08](https://github.com/akamai/terraform-templates-modules/commit/d351d08639e61e9388c948be6470fa44ccc8af7d))



# [2.0.0](https://github.com/akamai/terraform-templates-modules/compare/v1.5.0...v2.0.0) (2026-07-17)


### Bug Fixes

* **aapasm:** added fix for CR and moved rate accounting type to aggregated ([e7ce10e](https://github.com/akamai/terraform-templates-modules/commit/e7ce10e073ffdca664388492dd3bb428b9a268db))
* **dom:** removed late validation, updated versions.tf ([e212185](https://github.com/akamai/terraform-templates-modules/commit/e212185c56e66011cb63a88a168e965b82e2cd3d))


### Features

* **aapasm:** add ASN blocking and simplify reputation profiles ([30df923](https://github.com/akamai/terraform-templates-modules/commit/30df9231e04c02dd90e5ddcdf859c54351b56b38))
* **aapasm:** add multi-policy support for AAP+ASM templates ([442d13f](https://github.com/akamai/terraform-templates-modules/commit/442d13f9f074befd6282d3ad5535a1b433c94cbf))
* **dom:** add Domain Ownership Management module ([28cf7eb](https://github.com/akamai/terraform-templates-modules/commit/28cf7eb13fc64f1350a5b7b735355a7920dad593))
* **dom:** add Domain Ownership Management module with README documentation ([7abc32f](https://github.com/akamai/terraform-templates-modules/commit/7abc32fbd5217eedbad11275435f8e242909aabc))


### BREAKING CHANGES

* **aapasm:** Replaced single-policy variables with policy_defaults + policies map. Module sources now reference security-config and security-policy modules.



# [1.5.0](https://github.com/akamai/terraform-templates-modules/compare/v1.4.0...v1.5.0) (2026-07-02)


### Bug Fixes

* **docs:** revert third-party-cert README formatting ([064ce30](https://github.com/akamai/terraform-templates-modules/commit/064ce30e35e5df14d8de6c75d47bdde55c5033a4))
* **ds2:** remove module terraform-docs config ([aba0622](https://github.com/akamai/terraform-templates-modules/commit/aba062216f523ab6f912c22c59df506f16a33ddb))


### Features

* **ds2:** drop cpcode, complete connector types and stream options ([8217d7c](https://github.com/akamai/terraform-templates-modules/commit/8217d7cbfb657ef3d863bd608a60fc1ecde6d64d))
* **ds2:** remove unnecessary files ([f7c7332](https://github.com/akamai/terraform-templates-modules/commit/f7c73327c572acef61b4455ffbcd548d115de434))



# [1.4.0](https://github.com/akamai/terraform-templates-modules/compare/v1.3.4...v1.4.0) (2026-06-16)


### Bug Fixes

* correct logic for default cp code ([9c48a55](https://github.com/akamai/terraform-templates-modules/commit/9c48a55f6820c6bf6d74bcffda9b57e605247aa5))
* set akamai provider version to minimum of 10.1 ([f911ea3](https://github.com/akamai/terraform-templates-modules/commit/f911ea3903386b58dfd40171fc94f62735149f90))


### Features

* Updated rule format to v2026_02_16 ([0641bc6](https://github.com/akamai/terraform-templates-modules/commit/0641bc614aae7d25e48d562682857f8ce97733b0))



## [1.3.4](https://github.com/akamai/terraform-templates-modules/compare/v1.3.3...v1.3.4) (2026-06-11)


### Bug Fixes

* variable fix by enabling certificate chain type ([bea287e](https://github.com/akamai/terraform-templates-modules/commit/bea287e3651c3890c85a211fdda877ec54761f2d))



## [1.3.3](https://github.com/akamai/terraform-templates-modules/compare/v1.3.2...v1.3.3) (2026-06-05)


### Bug Fixes

* Improve Branch Detection for main protection ([d5f2e39](https://github.com/akamai/terraform-templates-modules/commit/d5f2e391601dc41dc9ecbf2a61faa3ae1015f6a4))



## [1.3.2](https://github.com/akamai/terraform-templates-modules/compare/v1.3.1...v1.3.2) (2026-03-04)


### Bug Fixes

* **edns:** Update GH workflows and renamed module to edns ([447b28a](https://github.com/akamai/terraform-templates-modules/commit/447b28a87586dd2d7f1da67ea9bdf4edf0236538))



## [1.3.1](https://github.com/akamai/terraform-templates-modules/compare/v1.3.0...v1.3.1) (2026-03-04)


### Bug Fixes

* **ci:** allow actions self-commits and merges ([67db719](https://github.com/akamai/terraform-templates-modules/commit/67db71968eb41075d5b4a16c2d73684b235bc300))



# [1.3.0](https://github.com/akamai/terraform-templates-modules/compare/v1.2.0...v1.3.0) (2026-03-03)


### Bug Fixes

* **bmp:** Updated workflows, directory names, main.tf ([17510bc](https://github.com/akamai/terraform-templates-modules/commit/17510bc623354f52ede7d9d19e709995b2a2ca18))
* **bmp:** Updated workflows, docs ([441184b](https://github.com/akamai/terraform-templates-modules/commit/441184b02dbc9520339ea435361837349490574c))


### Features

* **bmp:** Integrate BMP ([f3636cd](https://github.com/akamai/terraform-templates-modules/commit/f3636cd527aaca445aa040444a64094059531bc0))



# [1.2.0](https://github.com/akamai/terraform-templates-modules/compare/v1.1.2...v1.2.0) (2026-03-02)


### Features

* **EDNS:** New module for EDNS ([bf45f5f](https://github.com/akamai/terraform-templates-modules/commit/bf45f5f9fc747e0525df7d87e2437eb0f2bccf46))



## [1.1.2](https://github.com/akamai/terraform-templates-modules/compare/v1.1.1...v1.1.2) (2026-02-16)


### Bug Fixes

* **certs:** removed default edgerc file and section ([b94a6dc](https://github.com/akamai/terraform-templates-modules/commit/b94a6dce7b38b778a0faf32120618daff15d3785))
* **certs:** removed default edgerc file and section ([cde31a2](https://github.com/akamai/terraform-templates-modules/commit/cde31a283c0385402f633ca3a2f137eca6835080))



## [1.1.1](https://github.com/akamai/terraform-templates-modules/compare/v1.1.0...v1.1.1) (2026-02-11)


### Bug Fixes

* **ci:** pass values between steps in the correct way ([4005b2d](https://github.com/akamai/terraform-templates-modules/commit/4005b2d5738add6dbbae4a50bc9e0dc4bb013a73))



# [1.1.0](https://github.com/akamai/terraform-templates-modules/compare/v1.0.0...v1.1.0) (2026-02-10)


### Features

* **cps:** new modules for dv-san and third-party certs ([68a8759](https://github.com/akamai/terraform-templates-modules/commit/68a8759737c8d92de05ead0643ffd994e3dff0ed))
* **cps:** updated workflows for third party and dv san ([5ad9fa8](https://github.com/akamai/terraform-templates-modules/commit/5ad9fa8132f28feb2e8826d3694c047a5cc47666))



# [1.0.0](https://github.com/akamai/terraform-templates-modules/compare/v0.1.0...v1.0.0) (2026-01-28)


### Features

* **ci:** fix incorrect repository references ([d2d1757](https://github.com/akamai/terraform-templates-modules/commit/d2d1757371abb490cdc8fd9503a55842c4a477f5))


### BREAKING CHANGES

* **ci:** fix incorrect references to the repositories, these should point to the Akamai repositories



# [0.1.0](https://github.com/akamai/terraform-templates-modules/compare/bd52b882761a4b997a2f9ad638ed7aaee5bad7cf...v0.1.0) (2026-01-28)


### Features

* sync with prod/internal version ([bd52b88](https://github.com/akamai/terraform-templates-modules/commit/bd52b882761a4b997a2f9ad638ed7aaee5bad7cf))


### BREAKING CHANGES

* initial fully synchronized version with internal version



