export interface DownstreamReference {
  name: string;
  latitude: number;
  longitude: number;
  positionSource: string;
  riverSource: string;
}

const stationCatalogue = "https://iahs.info/uploads/dms/15500.34-183-190-359-41-KHOMSI-IAHS-approved-100513CORR.pdf#page=3";

const abadla: DownstreamReference = {
  name: "Oued Tensift à Abadla, après la confluence du N’fis",
  latitude: 31.72,
  longitude: -8.57,
  positionSource: stationCatalogue,
  riverSource: "https://www.researchgate.net/publication/257673026_An_Integrated_DSS_for_Groundwater_Management_Based_on_Remote_Sensing_The_Case_of_a_Semi-arid_Aquifer_in_Morocco",
};

export const downstreamReferences: Partial<Record<string, DownstreamReference>> = {
  "Lalla Takerkoust": abadla,
  "Yacoub El Mansour": abadla,
  "Abou El Abess Sebti": {
    name: "Oued Tensift à Talmest, en aval du bassin de l’Assif El Mal",
    latitude: 31.87,
    longitude: -9.27,
    positionSource: stationCatalogue,
    riverSource: "https://www.academia.edu/90941956/Integrated_water_resources_management_at_the_watershed_level_case_of_the_Tensift_basin_in_Morocco",
  },
  "Bge My abdrhmane": {
    name: "Oued Ksob à Adamna",
    // Station DGH 111/51 : X = 92 900 m, Y = 104 150 m. Lambert Nord Maroc (EPSG:26191) vers WGS 84.
    latitude: 31.45561,
    longitude: -9.68216,
    positionSource: "https://openjicareport.jica.go.jp/pdf/11657608_16.pdf#page=6",
    riverSource: "https://www.mdpi.com/2076-3263/13/12/382",
  },
  "Sd Mohamed Ben Slimane El Jazouli": {
    name: "Oued Igouzoulene près de Tafedna",
    latitude: 31.09076,
    longitude: -9.81712,
    positionSource: "https://mapcarta.com/fr/17438936",
    riverSource: "https://www.mdpi.com/2076-3263/13/12/382",
  },
};
