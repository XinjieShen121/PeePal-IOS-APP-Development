/// Boston restrooms the team collected in 2024. People who aren't signed in see these,
/// in place of the three made-up addresses the first version showed.
enum StarterRestrooms {
    static let all: [Restroom] = [
        Restroom(name: "Boston Public Library, Brighton", address: "40 Academy Hill Road, Boston, MA 02135", latitude: 42.3476, longitude: -71.1528, hours: "11:00 AM - 8:00 PM", features: [.open, .accessible]),
        Restroom(name: "Copley Place", address: "100 Huntington Ave, Boston, MA 02116", latitude: 42.347, longitude: -71.0786, hours: "10:00 AM - 8:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Boston Public Library, Central", address: "700 Boylston St, Boston, MA 02116", latitude: 42.3492, longitude: -71.0776, hours: "9:00 AM - 9:00 PM", features: [.open, .accessible]),
        Restroom(name: "South Station", address: "700 Atlantic Ave, Boston, MA 02110", latitude: 42.3522, longitude: -71.0551, hours: "24 Hours", features: [.open, .accessible, .passcode]),
        Restroom(name: "Quincy Market", address: "4 S Market St, Boston, MA 02109", latitude: 42.3598, longitude: -71.0534, hours: "10:00 AM - 9:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Boston Public Library, Chinatown", address: "2 Boylston St, Boston, MA 02116", latitude: 42.3521, longitude: -71.0631, hours: "10:00 AM - 9:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Boston Harbor Hotel", address: "70 Rowes Wharf, Boston, MA 02110", latitude: 42.3571, longitude: -71.0499, hours: "24 Hours", features: [.open, .accessible, .tampons]),
        Restroom(name: "City Toilet, Atlantic Avenue", address: "206 Atlantic Ave, Boston, MA 02110", latitude: 42.3602, longitude: -71.0518, hours: "24 Hours", features: [.open, .accessible]),
        Restroom(name: "BCYF Paris Street", address: "112 Paris Street, Boston, MA 02128", latitude: 42.3728, longitude: -71.0375, hours: "9:00 AM - 5:00 PM", features: [.open, .accessible, .passcode]),
        Restroom(name: "Boston East Apartments", address: "126 Border St, Boston, MA 02129", latitude: 42.3736, longitude: -71.0409, hours: "10:00 AM - 6:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Battery Wharf Boston Hotel", address: "3 Battery Wharf, Boston, MA 02109", latitude: 42.3672, longitude: -71.0505, hours: "24 Hours", features: [.open, .accessible, .tampons]),
        Restroom(name: "BCYF Nazzaro", address: "30 N Bennet St, Boston, MA 02113", latitude: 42.3653, longitude: -71.0545, hours: "6:30 AM - 9:00 PM", features: [.open, .accessible, .tampons, .passcode]),
        Restroom(name: "Boston Public Library, North End", address: "25 Parmenter St, Boston, MA 02113", latitude: 42.364, longitude: -71.0549, hours: "10:00 AM - 6:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Boston Public Library, Egleston Square", address: "2044 Columbus Ave, Boston, MA 02119", latitude: 42.3141, longitude: -71.0957, hours: "10:00 AM - 6:00 PM", features: [.open, .accessible, .tampons]),
        Restroom(name: "Fan Pier Boston", address: "1 Marina Park Dr, Boston, MA 02210", latitude: 42.3532, longitude: -71.0453, hours: "24 Hours", features: [.open, .accessible])
    ]
}
