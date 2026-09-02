#' Declare safe 3D geometric anisotropy
#' @export
aniso_3d <- function(azimuth = 0, dip = 0, roll = 0, ratio_h = 1, ratio_v = 1, allow_roll = FALSE) {
  if (!isTRUE(allow_roll) && !isTRUE(all.equal(as.numeric(roll),0))) .gs_abort("Nonzero `roll` is gated because the inherited GSLIB third-angle convention requires independent validation. Set `allow_roll = TRUE` only for expert validation.", "agrigeostat_error_3d")
  if (isTRUE(allow_roll) && !isTRUE(all.equal(as.numeric(roll),0))) .gs_warn("Using nonzero 3D roll. Verify the gstat/GSLIB third-angle convention independently.", "agrigeostat_warning_3d")
  Anisotropy3DSpec(azimuth=as.numeric(azimuth),dip=as.numeric(dip),roll=as.numeric(roll),ratio_h=as.numeric(ratio_h),ratio_v=as.numeric(ratio_v),allow_roll=isTRUE(allow_roll))
}
