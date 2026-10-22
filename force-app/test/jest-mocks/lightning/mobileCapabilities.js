export const getLocationService = jest.fn().mockReturnValue({
  isAvailable: jest.fn().mockReturnValue(false),
  getCurrentPosition: jest.fn()
});
